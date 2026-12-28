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

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    init(environment: AppEnvironment, composition: AppComposition) {
        self.environment = environment
        _router = State(initialValue: composition.router)
        previewSession = composition.previewSession
        settings = composition.settings
        account = composition.account
    }

    var body: some View {
        ZStack {
            PratoColor.background.ignoresSafeArea()
            screen
                .transition(.opacity)
        }
        // Apple Health turned back on (2c): "Mandei suas N refeições…" on top of the current screen.
        .healthBackfillNotice(router.today.health)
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
        }
        .onChange(of: scenePhase) { old, new in
            guard HealthActivation.shouldRun(from: old, to: new) else { return }
            Task { await router.today.health?.appBecameActive() }
            Task { await account?.appBecameActive() }
        }
    }

    @ViewBuilder
    private var screen: some View {
        switch router.screen {
        case .login:
            if let account {
                LoginScreen(session: account, onFinish: router.loginFinished)
            }
        case .camera:
            CameraScreen(
                viewModel: router.camera,
                previewSession: previewSession,
                todayTotal: router.todayTotal,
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
