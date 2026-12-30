import AVFoundation
import Core
import DesignSystem
import SwiftUI

/// Shows the screen the router is on (entry, questionnaire, camera, plate, and the home or the day list) and the DEV/QA badge on top.
struct RootView: View {
    let environment: AppEnvironment
    @State private var router: AppRouter
    private let previewSession: AVCaptureSession?
    private let settings: SettingsInfo
    private let account: AccountSession?
    private let foodNames: ([FoodID]) -> [String]

    /// The ring on its way to the next screen.
    @State private var handoff: RingHandoff?
    /// The photo of the plate and the camera button.
    @State private var flights = HomeFlights()
    /// Where the ring of the result is, to leave from there.
    @State private var resultRing: RingPlace?
    /// Where the top of the home ends: the notices go below it.
    @State private var homeHeaderEnd: CGFloat?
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
        foodNames = composition.foodNames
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
                RingHandoffView(handoff: handoff) { self.handoff = nil }
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .animation(.easeOut(duration: LoginTiming.fade.seconds), value: handoff == nil)
        .homeFlights(flights, router: router)
        // Apple Health turned back on (2c): "Mandei suas N refeições…" on top of the current screen.
        // Both notices wait for the end of the questionnaire.
        .healthBackfillNotice(asksGoal ? nil : router.today.health, below: isOnHome ? homeHeaderEnd : nil)
        // The access was removed in the Apple Account (RN13).
        .accountEndedNotice(
            asksGoal ? nil : account,
            after: router.today.health,
            isSpeaking: (router.plateViewModel?.isSpeaking ?? router.photoPlate?.isSpeaking) == true,
            below: isOnHome ? homeHeaderEnd : nil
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
        // Signed out, or deleted the account.
        .onChange(of: account?.isEntryDue) { router.openEntryIfNeeded() }
        // Midnight, another time zone or another clock.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            router.dayMayHaveChanged()
        }
        .onChange(of: scenePhase) { old, new in
            if new == .active { router.dayMayHaveChanged() }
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

    private var asksGoal: Bool { router.screen == .goal }
    private var isOnHome: Bool { router.showsHome && router.screen == .today }

    /// Closed after signing in; open, as in the icon, without an account.
    private func leaveEntry(ringFrame: CGRect?) {
        let isClosed = account?.state.isSignedIn == true
        let progress = isClosed ? PlateMarkGeometry.closedProgress : PlateMarkGeometry.openProgress
        leave(from: ringFrame.map { RingPlace(mark: $0, progress: progress) }, to: router.loginFinished)
    }

    /// From the result, the ring empties to become the day, or becomes the shutter. From the other screens there is no ring: only a fade.
    private func leaveQuestionnaire() {
        let model = router.questionnaire
        let showsRing = model?.path.last == .result && model?.result?.calories != nil
        leave(
            from: showsRing ? resultRing : nil,
            lasting: router.showsHome ? LoginTiming.resultToHome : LoginTiming.handoff,
            to: router.questionnaireFinished
        )
    }

    /// The ring moves above both screens, so first it takes the place of the one that is there.
    private func leave(
        from ring: RingPlace?,
        lasting duration: Duration = LoginTiming.handoff,
        to next: @escaping () -> Void
    ) {
        handoff = RingHandoff(from: ring, reduceMotion: reduceMotion)
        handoff?.duration = duration
        guard handoff != nil else {
            next()
            return
        }
        inOneFrame(next)
    }

    /// What flies first takes the place of what is on screen.
    private func inOneFrame(_ next: @escaping () -> Void) {
        Task {
            try? await Task.sleep(for: LoginTiming.oneFrame)
            next()
        }
    }

    /// In the home, the photo flies from the plate to the ring.
    private func mealSaved(_ meal: MealRecord) {
        guard router.showsHome, flights.photoLeaves(with: meal, reduceMotion: reduceMotion) else {
            router.mealSaved(meal)
            return
        }
        inOneFrame { router.mealSaved(meal) }
    }

    private func openCameraFromHome() {
        // Already on its way.
        guard flights.button == nil else { return }
        guard flights.buttonLeaves(reduceMotion: reduceMotion) else {
            router.openCameraFromHome()
            return
        }
        inOneFrame(router.openCameraFromHome)
    }

    private func questionnaireRing(_ model: QuestionnaireModel) -> QuestionnaireRing {
        QuestionnaireRing(
            isArriving: handoff?.isLanding == false && !model.hasFinished,
            hasLeft: handoff != nil && model.hasFinished,
            onBars: { if !model.hasFinished { handoff?.destination = .firstBar(of: $0) } },
            onResult: { resultRing = RingPlace(mark: $0, progress: PlateMarkGeometry.closedProgress) }
        )
    }

    private var personName: String? {
        guard case let .signedIn(account) = account?.state else { return nil }
        return account.name?.value
    }

    @ViewBuilder
    private var screen: some View {
        switch router.screen {
        case .login:
            if let account {
                LoginScreen(session: account, hidesRing: handoff != nil, onFinish: leaveEntry)
                    // Fades out over the screen that is already there.
                    .transition(.opacity)
                    .zIndex(2)
            }
        case .goal:
            if let questionnaire = router.questionnaire {
                QuestionnaireScreen(
                    model: questionnaire,
                    name: personName,
                    hasMeals: router.questionnaireMentionsMeals
                )
                .environment(\.questionnaireRing, questionnaireRing(questionnaire))
                .onAppear(perform: router.questionnaireShown)
                .onChange(of: questionnaire.hasFinished) { leaveQuestionnaire() }
                .transition(.opacity)
                .zIndex(1)
            }
        case .camera:
            CameraScreen(
                viewModel: router.camera,
                previewSession: previewSession,
                todayTotal: router.todayTotal,
                startDelay: router.cameraStartDelay,
                isShutterArriving: flights.button != nil,
                onShutterFrame: {
                    handoff?.destination = .shutter($0)
                    flights.shutterFound($0)
                },
                onOpenToday: router.openToday,
                onPhoto: router.photoTaken
            )
        case .plate:
            plate
                // Fades out over the home, that is already there while the photo flies.
                .transition(.opacity)
                .zIndex(router.showsHome ? 1 : 0)
        case .today:
            if router.showsHome {
                home
                    // Under the plate, and above the camera, over which it fades out.
                    .transition(.opacity)
                    .zIndex(0.5)
            } else {
                TodayScreen(viewModel: router.today, settings: settings, onOpenCamera: router.openCamera)
            }
        }
    }
}

private extension RootView {
    @ViewBuilder
    var plate: some View {
        let photoLink = PlatePhotoLink(isAway: flights.photo != nil) { flights.platePhoto = $0 }
        if let plate = router.photoPlate {
            PhotoPlateScreen(
                viewModel: plate,
                photoLink: photoLink,
                onCancel: router.plateCancelled,
                onClose: router.plateClosed,
                onSaved: mealSaved
            )
        } else if let plate = router.plateViewModel {
            PlateScreen(viewModel: plate, photoLink: photoLink, onCancel: router.plateCancelled, onSaved: mealSaved)
        }
    }

    var home: some View {
        HomeScreen(
            viewModel: router.today,
            settings: settings,
            name: personName,
            links: HomeLinks(
                foodNames: foodNames,
                isRingArriving: handoff != nil,
                flights: flights,
                onRingPlace: { handoff?.destination = $0 },
                onHeaderEnd: { homeHeaderEnd = $0 },
                onOpenCamera: openCameraFromHome
            )
        )
        .onAppear(perform: router.homeShown)
    }
}
