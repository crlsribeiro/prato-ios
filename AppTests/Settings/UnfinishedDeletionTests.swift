import Core
import Foundation
import Testing
@testable import Prato

/// The app closed between two steps: the next launch asks, and never deletes by itself (G9).
@MainActor
@Suite("Settings · Unfinished deletion")
struct UnfinishedDeletionTests {
    typealias Snapshot = DeletionTestRig.Snapshot
    typealias Step = DeletionTestRig.Step
    private let rig: DeletionTestRig

    init() throws {
        rig = try DeletionTestRig()
    }

    // MARK: Closing between the steps

    @Test("Closed after each step: it asks first, and finishing leaves nothing", .tags(.acceptance), arguments:
        Step.allCases, [true, false])
    func finishAccountAndMeals(step: Step, dailyGoal: Bool) async throws {
        try await rig.closeApp(after: step, asking: .accountAndMeals, dailyGoal: dailyGoal)
        let before = rig.snapshot

        let launch = await rig.relaunch(dailyGoal: dailyGoal)
        let unfinished = launch.unfinished
        let actions = launch.actions
        let session = launch.session
        #expect(unfinished.isAsking)
        #expect(rig.snapshot == before, "Nothing is deleted before the answer")

        await unfinished.finish(actions)

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 0, hasAnswers: false, mark: nil))
        #expect(rig.health.store.meals.isEmpty)
        #expect(session.state == .signedOut)
        #expect(!unfinished.deletion.didFail)
        #expect(!unfinished.deletion.showsNextStep, "The steps at Apple are not repeated")
        #expect(await !rig.relaunch(dailyGoal: dailyGoal).unfinished.isAsking)
    }

    @Test("Closed while deleting only the account: finishing never touches the meals", arguments: [
        Step.markedOnly, .accountGone, .answersGone
    ])
    func finishOnlyAccount(step: Step) async throws {
        try await rig.closeApp(after: step, asking: .account)

        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let actions = launch.actions
        #expect(unfinished.isAsking)
        await unfinished.finish(actions)

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 3, hasAnswers: false, mark: nil))
        #expect(rig.health.store.meals.count == 3)
    }

    @Test("Manter o que ficou: nada sai e a pergunta não volta", .tags(.acceptance), arguments: Step.allCases)
    func keep(step: Step) async throws {
        try await rig.closeApp(after: step, asking: .accountAndMeals)
        let before = rig.snapshot

        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let session = launch.session
        unfinished.keep()

        let expected = Snapshot(
            hasAccount: before.hasAccount, meals: before.meals, hasAnswers: before.hasAnswers, mark: nil
        )
        #expect(rig.snapshot == expected)
        unfinished.isAsking = false
        unfinished.askIfNeeded(session, actions: launch.actions)
        #expect(!unfinished.isAsking)
        #expect(await !rig.relaunch().unfinished.isAsking)
    }

    @Test("Closed again without an answer: the question comes back")
    func closedOnTheQuestion() async throws {
        try await rig.closeApp(after: .accountGone, asking: .accountAndMeals)

        _ = await rig.relaunch()

        #expect(await rig.relaunch().unfinished.isAsking)
        #expect(rig.snapshot.meals == 3)
    }

    // MARK: When it asks

    @Test("Without a mark it never asks")
    func nothingUnfinished() async throws {
        try await rig.saveMeals(1)

        #expect(await !rig.relaunch().unfinished.isAsking)
    }

    @Test("It waits for the Keychain, and for Settings to close")
    func waits() async throws {
        try await rig.closeApp(after: .markedOnly, asking: .account)
        rig.account.store.failsToLoad = true
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let session = launch.session
        #expect(session.state == .loading)
        #expect(!unfinished.isAsking)

        rig.account.store.failsToLoad = false
        session.isSettingsOpen = true
        await session.appBecameActive()
        unfinished.askIfNeeded(session, actions: launch.actions)
        #expect(!unfinished.isAsking)

        session.isSettingsOpen = false
        unfinished.askIfNeeded(session, actions: launch.actions)
        #expect(unfinished.isAsking)
    }

    @Test("A deletion of this launch is not an unfinished one when the person comes back to the app")
    func notWhileDeleting() async throws {
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let session = launch.session
        _ = rig.makeSupport().begin(.accountAndMeals)

        unfinished.askIfNeeded(session, actions: launch.actions)

        #expect(!unfinished.isAsking)
    }

    @Test("Without the login there is no question")
    func withoutLogin() async throws {
        try await rig.closeApp(after: .markedOnly, asking: .account)
        let unfinished = UnfinishedDeletion(marker: rig.marker)

        unfinished.askIfNeeded(nil, actions: nil)

        #expect(!unfinished.isAsking)
    }

    // MARK: Failures while finishing

    @Test("Finishing fails in the Keychain: says so, can try again, and the mark stays until it works")
    func keychainFails() async throws {
        try await rig.closeApp(after: .markedOnly, asking: .accountAndMeals)
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let actions = launch.actions
        rig.account.store.failsToDelete = true

        await unfinished.finish(actions)
        #expect(unfinished.deletion.didFail)
        #expect(rig.snapshot == Snapshot(hasAccount: true, meals: 3, hasAnswers: true, mark: .accountAndMeals))

        rig.account.store.failsToDelete = false
        await unfinished.deletion.tryAgain(actions)
        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 0, hasAnswers: false, mark: nil))
    }

    @Test("Finishing fails in the meals, with the account already gone: the result says what is left")
    func mealsFail() async throws {
        try await rig.closeApp(after: .accountGone, asking: .accountAndMeals)
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let actions = launch.actions
        rig.health.repository.failsToDelete = true

        await unfinished.finish(actions)

        #expect(unfinished.deletion.showsNextStep)
        #expect(unfinished.deletion.summary == AccountDeletedModel(meals: .couldNotDelete, answers: .stillHere))
        #expect(rig.snapshot.mark == .accountAndMeals)
    }

    @Test("Finishing without permission in Apple Health: the result says that the meals may stay there")
    func healthMayStay() async throws {
        try await rig.closeApp(after: .mealsGone, asking: .accountAndMeals)
        rig.health.store.currentAccess = .denied
        rig.health.store.deleteError = .notAuthorized
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let actions = launch.actions

        await unfinished.finish(actions)

        #expect(unfinished.deletion.showsNextStep)
        #expect(unfinished.deletion.summary.mealsKey == "account.deleted.healthMayStay")
    }

    @Test("Only the answers failed: meals saved after that survive the question of the next launch")
    func newMealsSurvive() async throws {
        let actions = try await rig.makeActions()
        rig.goal.disk.failsToWrite = true
        rig.goal.disk.failsToRemove = true
        await AccountDeletion().deleteAccountAndMeals(actions)
        #expect(rig.snapshot.meals == 0)
        rig.goal.disk.failsToWrite = false
        try await rig.saveMeals(2)

        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let resumed = launch.actions
        #expect(unfinished.isAsking)
        await unfinished.finish(resumed)

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 2, hasAnswers: false, mark: nil))
    }

    @Test("Finishing with the camera on screen refreshes the total of the day")
    func refreshesThePill() async throws {
        try await rig.closeApp(after: .accountGone, asking: .accountAndMeals)
        let launch = await rig.relaunch()
        let unfinished = launch.unfinished
        let actions = launch.actions
        var mealsWhenRefreshed: Int?

        await unfinished.finish(actions.afterMeals { mealsWhenRefreshed = rig.snapshot.meals })

        #expect(mealsWhenRefreshed == 0)
    }

    // MARK: Privacy

    @Test("The mark says only what was asked")
    func markContent() {
        rig.marker.scope = .accountAndMeals
        #expect(rig.account.defaults.string(forKey: "account.deletionInProgress") == "accountAndMeals")
        rig.marker.scope = .account
        #expect(rig.account.defaults.string(forKey: "account.deletionInProgress") == "account")
        rig.account.defaults.set("something else", forKey: DeletionMarker.entry)
        #expect(rig.marker.scope == nil)
    }
}
