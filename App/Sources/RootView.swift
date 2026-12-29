import AVFoundation
import DesignSystem
import SwiftUI

/// Shows the screen the router is on (entry, camera, plate or today) and the DEV/QA badge on top.
struct RootView: View {
    let environment: AppEnvironment
    @State private var router: AppRouter
    private let previewSession: AVCaptureSession?
    private let settings: SettingsInfo
    private let account: AccountSession?

    /// The ring of the entry on its way to the shutter.
    @State private var handoff: PlateHandoff?
    /// "A exclusão não terminou.", asked once per launch.
    @State private var unfinishedDeletion: UnfinishedDeletion

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    init(environment: AppEnvironment, composition: AppComposition) {
        self.environment = environment
        _router = State(initialValue: composition.router)
        previewSession = composition.previewSession
        settings = composition.settings
        account = composition.account
        _unfinishedDeletion = State(
            initialValue: UnfinishedDeletion(marker: composition.settings.deletionSupport?.marker)
        )
    }

    var body: some View {
        ZStack {
            PratoColor.background.ignoresSafeArea()
            screen
                .transition(.opacity)
        }
        .overlay {
            if let handoff {
                PlateHandoffView(handoff: handoff) { self.handoff = nil }
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .animation(.easeOut(duration: LoginTiming.fade.seconds), value: handoff == nil)
        // Apple Health turned back on (2c): "Mandei suas N refeições…" on top of the current screen.
        .healthBackfillNotice(router.today.health)
        // The access was removed in the Apple Account (RN13).
        .accountEndedNotice(
            account,
            after: router.today.health,
            isSpeaking: router.plateViewModel?.isSpeaking == true
        )
        .unfinishedDeletionQuestion(unfinishedDeletion, actions: deletionActions)
        // Dev and QA only: the badge takes its own row so it never covers a screen's top bar.
        .safeAreaInset(edge: .top, spacing: 0) {
            if let badge = environment.badgeTitle {
                Text(verbatim: badge)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 2)
                    .pratoGlass()
                    .allowsHitTesting(false)
                    .accessibilityLabel(Text("root.environment \(badge)"))
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .easeInOut(duration: 0.3), value: router.screen)
        // Apple Health (flag on only): retry pending meals and deletions at launch and on return.
        .task {
            await router.today.health?.appBecameActive()
        }
        // Account (flag on only): read after the first frame, checked again on return.
        .task {
            await account?.start()
            unfinishedDeletion.askIfNeeded(account, actions: deletionActions)
        }
        .onChange(of: scenePhase) { old, new in
            guard HealthActivation.shouldRun(from: old, to: new) else { return }
            Task { await router.today.health?.appBecameActive() }
            Task {
                await account?.appBecameActive()
                unfinishedDeletion.askIfNeeded(account, actions: deletionActions)
            }
        }
    }

    /// `nil` with the `login` flag off: there is no account to delete.
    private var deletionActions: AccountDeletionActions? {
        guard let account else { return nil }
        return AccountDeletionActions(session: account, today: router.today, support: settings.deletionSupport)
            .afterMeals(router.refreshPill)
    }

    /// The ring moves above both screens, so first it takes the place of the one in the entry.
    private func leaveEntry(ringFrame: CGRect?) {
        handoff = PlateHandoff(ring: ringFrame, isClosed: account?.state.isSignedIn == true, reduceMotion: reduceMotion)
        guard handoff != nil else {
            router.loginFinished()
            return
        }
        Task {
            try? await Task.sleep(for: LoginTiming.oneFrame)
            router.loginFinished()
        }
    }

    @ViewBuilder
    private var screen: some View {
        switch router.screen {
        case .login:
            if let account {
                LoginScreen(session: account, hidesRing: handoff != nil, onFinish: leaveEntry)
                    // Fades out over the camera that is already there.
                    .transition(.opacity)
                    .zIndex(1)
            }
        case .camera:
            CameraScreen(
                viewModel: router.camera,
                previewSession: previewSession,
                todayTotal: router.todayTotal,
                startDelay: router.cameraStartDelay,
                onShutterFrame: { handoff?.shutter = $0 },
                onOpenToday: router.openToday,
                onPhoto: router.photoTaken
            )
        case .plate:
            if let plate = router.plateViewModel {
                PlateScreen(viewModel: plate, onCancel: router.plateCancelled, onSaved: router.mealSaved)
            }
        case .today:
            TodayScreen(viewModel: router.today, settings: settings, onOpenCamera: router.openCamera)
        }
    }
}
