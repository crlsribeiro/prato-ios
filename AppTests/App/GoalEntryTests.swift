import Core
import Foundation
import Testing
@testable import Prato

/// When the questionnaire opens by itself, where it leads and what is counted (RN1, RN2, RN40).
@MainActor
@Suite("Goal · Entry")
struct GoalEntryTests {
    private let rig: QuestionnaireTestRig
    private let day = TodayTestRig()
    private let plate = PlateTestRig()
    private let counters = GoalCounters(defaults: TestDefaults.make())

    init() throws {
        rig = try QuestionnaireTestRig()
    }

    /// The app opening on what is on this iPhone.
    private func launch(account: AccountSession? = nil, dailyGoal: Bool = true) -> AppRouter {
        let plate = plate
        return AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: day.makeViewModel(),
            account: account,
            goal: dailyGoal ? rig.goal.makeBook() : nil,
            goalCounters: counters,
            makePlate: { _ in plate.makeViewModel() }
        )
    }

    private var counts: [Int] { GoalCounters.Event.allCases.map(counters.count) }

    /// What is in the file when the app opens.
    enum Saved: CaseIterable {
        case nothing
        case decided
        case unreadable
    }

    private func prepare(_ saved: Saved) throws {
        switch saved {
        case .nothing: break
        case .decided: try rig.goal.makeBook().save(.answered(.ana))
        case .unreadable: try rig.goal.putInFile("{")
        }
    }

    // MARK: First screen

    @Test("Without the entry, only who did not decide yet gets the questionnaire", arguments: [
        (true, Saved.nothing, AppRouter.Screen.goal),
        (true, .decided, .camera),
        (true, .unreadable, .camera),
        (false, .nothing, .camera),
        (false, .decided, .camera),
        (false, .unreadable, .camera)
    ])
    func launchRoute(dailyGoal: Bool, saved: Saved, expected: AppRouter.Screen) throws {
        try prepare(saved)

        let router = launch(dailyGoal: dailyGoal)

        #expect(router.screen == expected)
        #expect((router.questionnaire != nil) == (expected == .goal))
        #expect(router.cameraStartDelay == .zero)
    }

    @Test("The entry comes first, and then the same rule decides", arguments: [
        (true, Saved.nothing, AppRouter.Screen.goal),
        (true, .decided, .camera),
        (true, .unreadable, .camera),
        (false, .nothing, .camera),
        (false, .decided, .camera),
        (false, .unreadable, .camera)
    ])
    func afterTheEntry(dailyGoal: Bool, saved: Saved, expected: AppRouter.Screen) throws {
        try prepare(saved)
        let session = AccountTestRig().makeSession()
        let router = launch(account: session, dailyGoal: dailyGoal)
        #expect(router.screen == .login)
        #expect(router.questionnaire == nil)

        session.continueWithoutAccount()
        router.loginFinished()

        #expect(router.screen == expected)
        #expect(router.cameraStartDelay == (expected == .camera ? LoginTiming.cameraStartDelay : .zero))
    }

    @Test("The real app, by flag: the questionnaire once, and then the home or the camera", arguments: [
        (false, false), (false, true), (true, false), (true, true)
    ], Saved.allCases)
    func composition(flagsOn: (home: Bool, dailyGoal: Bool), saved: Saved) throws {
        try prepare(saved)
        let flags = FeatureFlags(
            plateRecognition: false, healthKitSync: false, skipWeight: false, scaleScan: false, login: false,
            home: flagsOn.home, dailyGoal: flagsOn.dailyGoal
        )
        let store = AppStore(container: try PersistenceController.makeContainer(inMemory: true), isTemporary: false)

        let next: AppRouter.Screen = flagsOn.home ? .today : .camera

        let composition = AppComposition(store: store, flags: flags, goalStore: rig.goal.makeStore())

        #expect(composition.router.screen == (flagsOn.dailyGoal && saved == .nothing ? .goal : next))
        #expect((composition.settings.homeCounters != nil) == flagsOn.home)
        #expect((composition.settings.goalCounters != nil) == flagsOn.dailyGoal)
        composition.router.questionnaire?.skip()
        composition.router.questionnaireFinished()
        #expect(composition.router.screen == next)
    }

    // MARK: Leaving

    @Test("Começar: grava, conta como concluído e segue para a câmera", .tags(.acceptance))
    func start() throws {
        let router = launch()
        let model = try #require(router.questionnaire)
        router.questionnaireShown()
        rig.goToHealth(model)
        model.choose(HealthAnswer.noneOfThem)
        model.continueFromHealth()
        model.start()

        router.questionnaireFinished()

        #expect(router.screen == .camera)
        #expect(router.questionnaire == nil)
        #expect(router.cameraStartDelay == LoginTiming.cameraStartDelay)
        #expect(counts == [1, 1, 0])
        #expect(launch().screen == .camera)
    }

    @Test("Pular ou recusar o consentimento: sem respostas, e não volta sozinho", .tags(.acceptance))
    func skip() throws {
        let router = launch()
        router.questionnaireShown()
        router.questionnaire?.skip()

        router.questionnaireFinished()

        #expect(router.screen == .camera)
        #expect(counts == [1, 0, 1])
        #expect(try rig.savedRecord().status == .skipped)
        #expect(launch().screen == .camera)
    }

    @Test("Tracking and no goal because of health also count as completed, without saying which")
    func completedWithoutGoal() throws {
        let router = launch()
        router.questionnaire?.choose(ObjectiveChoice.track)
        router.questionnaire?.continueFromObjective()

        router.questionnaireFinished()

        #expect(router.screen == .camera)
        #expect(counts == [0, 1, 0])
    }

    @Test("Fechar no meio: na próxima abertura pergunta de novo, vazio", .tags(.acceptance))
    func closedInTheMiddle() throws {
        let first = launch()
        first.questionnaireShown()
        rig.goToHealth(try #require(first.questionnaire))

        let second = launch()

        #expect(second.screen == .goal)
        #expect(second.questionnaire?.objective == nil)
        #expect(second.questionnaire?.form.isEmpty == true)
        #expect(!rig.goal.fileExists)
        #expect(counts == [1, 0, 0])
    }

    @Test("Going on without saving is neither completed nor skipped: the question comes back")
    func notSaved() throws {
        rig.goal.disk.failsToWrite = true
        let router = launch()
        router.questionnaire?.skip()

        router.questionnaireFinished()

        #expect(router.screen == .camera)
        #expect(counts == [0, 0, 0])
        #expect(launch().screen == .goal)
    }

    @Test("It only leaves when the questionnaire ended, and only once")
    func finishesOnce() throws {
        let router = launch()

        router.questionnaireFinished()
        #expect(router.screen == .goal)

        router.questionnaire?.skip()
        router.questionnaireFinished()
        router.openToday()
        router.questionnaireFinished()

        #expect(router.screen == .today)
        #expect(counts == [0, 0, 1])
    }

    @Test("Seen counts once, even if the screen appears again")
    func seenOnce() {
        let router = launch()

        router.questionnaireShown()
        router.questionnaireShown()

        #expect(counts == [1, 0, 0])
    }

    // MARK: Who already used the app

    @Test("Já usava o app: abre na pergunta e nenhuma refeição muda", .tags(.acceptance))
    func alreadyUsed() throws {
        let meal = day.meal(at: day.date(day: 1, hour: 12))
        try day.repository.save(meal)

        let router = launch()
        #expect(router.screen == .goal)
        #expect(router.questionnaireMentionsMeals)
        router.questionnaire?.skip()
        router.questionnaireFinished()

        #expect(try day.repository.latestMeals(limit: 5) == [meal])
    }

    @Test("Without any meal there is nothing to say about them")
    func neverUsed() {
        #expect(!launch().questionnaireMentionsMeals)
    }
}
