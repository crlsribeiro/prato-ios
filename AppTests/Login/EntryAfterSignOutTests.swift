import Core
import Foundation
import Testing
@testable import Prato

/// Leaving the account leads back to the entry, right away and in the next launches (RN2, RN10).
@MainActor
@Suite("Login · Entry after signing out")
struct EntryAfterSignOutTests {
    private let account = AccountTestRig()
    private let goal: GoalTestRig
    private let day = TodayTestRig()
    private let plate = PlateTestRig()
    private let homeCounters = HomeCounters(defaults: TestDefaults.make())

    init() throws {
        goal = try GoalTestRig()
        goal.clock.now = day.clock.now
        account.preferences.entryDecided = true
    }

    private func launch(_ session: AccountSession?, home: Bool = true, dailyGoal: Bool = false) -> AppRouter {
        let plate = plate
        return AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: day.makeViewModel(),
            account: session,
            goal: dailyGoal ? goal.makeBook() : nil,
            homeCounters: home ? homeCounters : nil,
            makePlate: { _ in plate.makeViewModel() }
        )
    }

    // MARK: Signing out

    @Test("Sair leva à tela de login, e dali o caminho é o de sempre", .tags(.acceptance, .regression),
          arguments: [(false, false), (false, true), (true, false), (true, true)], [false, true])
    func signOut(flags: (home: Bool, dailyGoal: Bool), hasAnswered: Bool) async throws {
        if hasAnswered { try goal.makeBook().save(.answered(.ana)) }
        let session = await account.makeSignedInSession()
        let router = launch(session, home: flags.home, dailyGoal: flags.dailyGoal)
        if router.screen == .goal {
            router.questionnaire?.skip()
            router.questionnaireFinished()
        }
        router.openToday()

        #expect(await session.signOut())
        #expect(session.isEntryDue)
        router.openEntryIfNeeded()
        #expect(router.screen == .login)

        session.continueWithoutAccount()
        router.loginFinished()
        // The questionnaire was already decided, answered or skipped: signing out keeps that.
        #expect(router.screen == (flags.home ? .today : .camera))
        #expect(!session.isEntryDue)
    }

    @Test("Quem ainda não decidiu o questionário passa por ele depois da entrada", .tags(.acceptance))
    func questionnaireNotDecided() async {
        let session = await account.makeSignedInSession()
        let router = launch(session, dailyGoal: true)
        #expect(router.screen == .goal)

        _ = await session.signOut()
        router.openEntryIfNeeded()
        #expect(router.screen == .login)
        #expect(router.questionnaire == nil)

        session.continueWithoutAccount()
        router.loginFinished()
        #expect(router.screen == .goal)
        #expect(router.questionnaire?.objective == nil)
    }

    @Test("Reabrir depois de sair: a tela de login continua até a pessoa escolher", .tags(.acceptance))
    func relaunch() async {
        _ = await account.makeSignedInSession().signOut()
        #expect(!account.preferences.entryDecided)

        let second = account.makeSession()
        #expect(launch(second).screen == .login)
        await second.start()
        #expect(second.needsEntry)

        second.continueWithoutAccount()
        #expect(launch(account.makeSession()).screen == .today)
    }

    @Test("Entrar de novo leva à home, com boas-vindas", .tags(.acceptance))
    func signInAgain() async {
        let session = await account.makeSignedInSession()
        let router = launch(session)
        _ = await session.signOut()
        router.openEntryIfNeeded()
        #expect(LoginScreenModel(state: session.state).phase == .ready)

        await session.signIn()
        #expect(LoginScreenModel(state: session.state).phase == .welcome(name: "Ana"))
        router.loginFinished()

        #expect(router.screen == .today)
        #expect(launch(account.makeSession()).screen == .today)
    }

    @Test("Sair que falha: a sessão e a tela não mudam", .tags(.acceptance))
    func failedSignOut() async {
        let session = await account.makeSignedInSession()
        let router = launch(session)
        account.store.failsToDelete = true

        #expect(await session.signOut() == false)
        router.openEntryIfNeeded()

        #expect(router.screen == .today)
        #expect(!session.isEntryDue)
        #expect(account.preferences.entryDecided)
    }

    @Test("Sair não apaga refeições nem respostas", .tags(.acceptance))
    func nothingElseLeaves() async throws {
        let meal = day.meal(at: day.date(day: 1, hour: 12))
        try day.repository.save(meal)
        try goal.makeBook().save(.answered(.ana))
        let session = await account.makeSignedInSession()

        _ = await session.signOut()
        launch(session, dailyGoal: true).openEntryIfNeeded()

        #expect(try day.repository.latestMeals(limit: 5) == [meal])
        #expect(try goal.makeStore().load()?.holdsAnswers == true)
    }

    // MARK: Deleting

    @Test("Apagar a conta: a tela de login espera a confirmação ser fechada", .tags(.acceptance),
          arguments: [false, true])
    func delete(withMeals: Bool) async {
        let session = await account.makeSignedInSession()
        let router = launch(session)
        session.isSettingsOpen = true

        if withMeals {
            #expect(await session.deleteAccount(andMeals: {}) == .accountAndMeals)
        } else {
            #expect(await session.deleteAccount())
        }
        #expect(session.needsEntry)
        #expect(!session.isEntryDue)

        session.isSettingsOpen = false
        #expect(session.isEntryDue)
        router.openEntryIfNeeded()
        #expect(router.screen == .login)
    }

    @Test("When the meals stay and the account comes back, nothing changes")
    func deletionUndone() async {
        let session = await account.makeSignedInSession()

        let outcome = await session.deleteAccount { throw FakeAccountStore.Failure() }

        #expect(outcome == .nothingDeleted)
        #expect(!session.needsEntry)
        #expect(account.preferences.entryDecided)
    }

    @Test("Finishing a deletion does not bring the entry back for who continued without an account")
    func finishingWithoutAccount() async {
        let session = account.makeSession()
        await session.start()

        #expect(await session.deleteAccount())
        #expect(await session.deleteAccount(andMeals: {}) == .accountAndMeals)

        #expect(!session.needsEntry)
    }

    // MARK: What does not change

    @Test("Sessão encerrada pela Apple: o aviso, sem mudar de tela", .tags(.acceptance))
    func revoked() async {
        let session = await account.makeSignedInSession()
        let router = launch(session)
        account.authorizer.status = .revoked

        await session.appBecameActive()
        router.openEntryIfNeeded()

        #expect(session.showsEndedNotice)
        #expect(!session.isEntryDue)
        #expect(router.screen == .today)
        #expect(launch(account.makeSession()).screen == .today)
    }

    @Test("Asked to sign out while Apple ends the session: the entry, without the notice")
    func revokedWhileSigningOut() async {
        let session = await account.makeSignedInSession()
        account.authorizer.status = .revoked
        account.store.onDelete = { await session.appBecameActive() }

        #expect(await session.signOut())

        #expect(session.isEntryDue)
        #expect(!session.showsEndedNotice)
    }

    @Test("Flag desligada: nunca vai para a tela de login", .tags(.acceptance), arguments: [false, true])
    func flagOff(home: Bool) {
        let router = launch(nil, home: home)
        router.openToday()

        router.openEntryIfNeeded()

        #expect(router.screen == .today)
    }

    @Test("A plate being built does not survive the entry")
    func plateIsForgotten() async {
        let session = await account.makeSignedInSession()
        let router = launch(session)
        router.photoTaken(PlatePhoto(thumbnailJPEG: nil, takenAt: day.clock.now))

        _ = await session.signOut()
        router.openEntryIfNeeded()

        #expect(router.screen == .login)
        #expect(router.plateViewModel == nil)
    }
}
