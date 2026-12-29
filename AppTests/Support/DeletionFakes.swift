import Core
import Foundation
import Testing
@testable import Prato

/// Account, meals, Apple Health and answers together, with the real file and the mark of the deletion.
@MainActor
final class DeletionTestRig {
    /// Where the app may close.
    enum Step: String, CaseIterable {
        case markedOnly, accountGone, mealsGone, answersGone
    }

    /// What is on the iPhone at one moment.
    struct Snapshot: Equatable {
        let hasAccount: Bool
        let meals: Int
        let hasAnswers: Bool
        let mark: DeletionScope?
    }

    struct Launch {
        let unfinished: UnfinishedDeletion
        let actions: AccountDeletionActions
        let session: AccountSession
    }

    let account = AccountTestRig()
    let health = HealthTestRig()
    let goal: GoalTestRig
    let marker: DeletionMarker

    init() throws {
        goal = try GoalTestRig()
        marker = DeletionMarker(defaults: account.defaults)
    }

    var snapshot: Snapshot {
        let kept = try? goal.makeStore().load()
        return Snapshot(
            hasAccount: account.store.item != nil,
            meals: health.repository.saved.count,
            hasAnswers: kept?.holdsAnswers ?? false,
            mark: marker.scope
        )
    }

    /// What a new launch builds. `dailyGoal: false` is the app with the flag off.
    func makeSupport(dailyGoal: Bool = true) -> AccountDeletionSupport {
        let book = AppComposition.makeGoalBook(enabled: dailyGoal, store: goal.makeStore())
        return AppComposition.makeDeletionSupport(goal: book, file: goal.makeStore(), defaults: account.defaults)
    }

    func makeToday() -> TodayViewModel {
        let clock = health.clock
        return TodayViewModel(
            repository: health.repository,
            health: health.makeCoordinator(),
            now: { clock.now },
            calendar: { [value = health.calendar] in value },
            sleep: { _ in }
        )
    }

    func saveMeals(_ count: Int) async throws {
        let coordinator = health.makeCoordinator()
        for index in 0..<count {
            let meal = health.lunch(minutesLater: -Double(index))
            _ = try await health.confirm(meal, with: coordinator)
            _ = await coordinator.undoWindowClosed(for: meal)
        }
    }

    /// Signed in as Ana, with meals and, if asked, the answers of the example.
    func makeActions(meals: Int = 3, answers: Bool = true, dailyGoal: Bool = true) async throws
        -> AccountDeletionActions {
        try await saveMeals(meals)
        if answers { try goal.makeBook().save(.answered(.ana)) }
        let session = await account.makeSignedInSession()
        return AccountDeletionActions(
            session: session, today: makeToday(), support: makeSupport(dailyGoal: dailyGoal)
        )
    }

    /// Leaves the iPhone as if the app had closed right after `step`.
    func closeApp(after step: Step, asking scope: DeletionScope, dailyGoal: Bool = true) async throws {
        try await saveMeals(3)
        try goal.makeBook().save(.answered(.ana))
        account.store.item = StoredAccount(
            userID: AccountTestRig.userID, name: "Ana", installID: account.preferences.installID
        )
        account.preferences.entryDecided = true
        let support = makeSupport(dailyGoal: dailyGoal)
        _ = support.begin(scope)
        guard step != .markedOnly else { return }
        try await account.store.delete()
        guard step != .accountGone else { return }
        if scope == .accountAndMeals { try makeToday().deleteAllMeals() }
        guard step != .mealsGone else { return }
        #expect(support.answers.erase() == .erased)
    }

    /// The next launch, after the Keychain was read.
    func relaunch(dailyGoal: Bool = true) async -> Launch {
        let support = makeSupport(dailyGoal: dailyGoal)
        let unfinished = UnfinishedDeletion(marker: support.marker)
        let session = account.makeSession()
        await session.start()
        let actions = AccountDeletionActions(session: session, today: makeToday(), support: support)
        unfinished.askIfNeeded(session, actions: actions)
        return Launch(unfinished: unfinished, actions: actions, session: session)
    }
}
