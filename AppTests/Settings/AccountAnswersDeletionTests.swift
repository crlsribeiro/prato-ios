import Core
import Foundation
import Testing
@testable import Prato

/// Deleting the account also deletes the answers (RN36): the order, each failure and the flag off.
@MainActor
@Suite("Settings · Delete account · Answers")
struct AccountAnswersDeletionTests {
    typealias Snapshot = DeletionTestRig.Snapshot
    private let rig: DeletionTestRig
    private let deletion = AccountDeletion()

    init() throws {
        rig = try DeletionTestRig()
    }

    // MARK: Scenarios

    @Test("Apagar só a conta: as respostas saem e as refeições ficam", .tags(.acceptance))
    func onlyAccount() async throws {
        let actions = try await rig.makeActions()

        await deletion.deleteOnlyAccount(actions)

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 3, hasAnswers: false, mark: nil))
        #expect(rig.health.store.meals.count == 3)
        #expect(deletion.showsNextStep)
        #expect(deletion.summary == AccountDeletedModel(meals: .stayed, answers: .deleted))
        #expect(deletion.summary.mealsKey == "account.deleted.mealsStay.goal")
    }

    @Test("Apagar conta e refeições: não resta resposta, meta ou refeição", .tags(.acceptance))
    func accountAndMeals() async throws {
        let actions = try await rig.makeActions()

        await deletion.deleteAccountAndMeals(actions)

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 0, hasAnswers: false, mark: nil))
        #expect(rig.health.store.meals.isEmpty)
        #expect(deletion.summary == AccountDeletedModel(meals: .deleted(inHealth: .deleted), answers: .deleted))
        // The questionnaire does not come back because of it.
        #expect(!rig.goal.makeBook().needsQuestionnaire)
    }

    @Test("Sair: as respostas e as refeições ficam", .tags(.acceptance))
    func signOut() async throws {
        try await rig.saveMeals(2)
        try rig.goal.makeBook().save(.answered(.ana))
        let session = await rig.account.makeSignedInSession()

        _ = await session.signOut()

        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 2, hasAnswers: true, mark: nil))
    }

    @Test("The account, the meals, the answers, then Apple Health, with the mark until the answers left")
    func order() async throws {
        let session = await rig.account.makeSignedInSession()
        try await rig.saveMeals(3)
        try rig.goal.makeBook().save(.answered(.ana))
        let today = rig.makeToday()
        var support = rig.makeSupport()
        var moments: [Snapshot] = []
        let erase = support.answers.erase
        support.answers.erase = {
            moments.append(rig.snapshot)
            return erase()
        }
        var actions = AccountDeletionActions(session: session, today: today, support: support)
        actions.accountAndMeals = {
            moments.append(rig.snapshot)
            return await session.deleteAccount(andMeals: {
                moments.append(rig.snapshot)
                try today.deleteAllMeals()
            })
        }
        actions.finishInHealth = {
            moments.append(rig.snapshot)
            return .deleted
        }

        await deletion.deleteAccountAndMeals(actions)

        #expect(moments == [
            Snapshot(hasAccount: true, meals: 3, hasAnswers: true, mark: .accountAndMeals),
            Snapshot(hasAccount: false, meals: 3, hasAnswers: true, mark: .accountAndMeals),
            Snapshot(hasAccount: false, meals: 0, hasAnswers: true, mark: .accountAndMeals),
            Snapshot(hasAccount: false, meals: 0, hasAnswers: false, mark: nil)
        ])
    }

    // MARK: A failure at each step

    @Test("The Keychain fails: nothing was deleted, the answers were not touched", arguments: [
        DeletionScope.account, .accountAndMeals
    ])
    func keychainFails(scope: DeletionScope) async throws {
        let actions = try await rig.makeActions()
        rig.account.store.failsToDelete = true
        let writes = rig.goal.disk.writes

        await delete(scope, actions)

        #expect(deletion.didFail)
        #expect(!deletion.showsNextStep)
        #expect(rig.snapshot == Snapshot(hasAccount: true, meals: 3, hasAnswers: true, mark: nil))
        #expect(rig.goal.disk.writes == writes)

        rig.account.store.failsToDelete = false
        await deletion.tryAgain(actions)
        #expect(!rig.snapshot.hasAnswers)
        #expect(rig.snapshot.mark == nil)
    }

    @Test("The meals fail: the account comes back and the answers were not touched")
    func mealsFail() async throws {
        let actions = try await rig.makeActions()
        rig.health.repository.failsToDelete = true
        let writes = rig.goal.disk.writes

        await deletion.deleteAccountAndMeals(actions)

        #expect(deletion.didFail)
        #expect(rig.snapshot == Snapshot(hasAccount: true, meals: 3, hasAnswers: true, mark: nil))
        #expect(rig.goal.disk.writes == writes)
    }

    @Test("The meals fail and the account does not come back: says what is left, and the mark stays")
    func mealsAndPutBackFail() async throws {
        let actions = try await rig.makeActions()
        rig.health.repository.failsToDelete = true
        rig.account.store.failsToSave = true

        await deletion.deleteAccountAndMeals(actions)

        #expect(deletion.summary == AccountDeletedModel(meals: .couldNotDelete, answers: .stillHere))
        #expect(rig.snapshot == Snapshot(hasAccount: false, meals: 3, hasAnswers: true, mark: .accountAndMeals))

        #expect(deletion.tryAnswersAgain(actions))
        #expect(!rig.snapshot.hasAnswers)
        #expect(rig.snapshot.mark == .accountAndMeals, "The meals are still to be deleted")
    }

    @Test("Falha ao apagar as respostas: diz que continuam e oferece tentar de novo", .tags(.acceptance), arguments: [
        DeletionScope.account, .accountAndMeals
    ])
    func answersFail(scope: DeletionScope) async throws {
        let actions = try await rig.makeActions()
        rig.goal.disk.failsToWrite = true
        rig.goal.disk.failsToRemove = true

        await delete(scope, actions)

        #expect(!deletion.didFail)
        #expect(deletion.showsNextStep)
        #expect(deletion.summary.answersKey == "goal.delete.stillHere")
        #expect(deletion.summary.mealsKey != "account.deleted.mealsStay.goal", "Never says that they were deleted")
        #expect(rig.snapshot.hasAnswers)
        // Only the answers are left: finishing later must not take meals saved from now on.
        #expect(rig.snapshot.mark == .account)

        #expect(!deletion.tryAnswersAgain(actions))
        #expect(deletion.summary.answers == .stillHere)

        rig.goal.disk.failsToWrite = false
        #expect(deletion.tryAnswersAgain(actions))
        #expect(deletion.summary.answers == .deleted)
        #expect(deletion.summary.answersKey == nil)
        #expect(!rig.snapshot.hasAnswers)
        #expect(rig.snapshot.mark == nil)
    }

    @Test("An answers file that does not open is deleted too")
    func unreadable() async throws {
        try rig.goal.putInFile("{")
        let actions = try await rig.makeActions(answers: false)
        #expect(actions.answersAreThere)

        await deletion.deleteOnlyAccount(actions)

        #expect(deletion.summary.answers == .deleted)
        #expect(rig.goal.makeBook().state == .decided(.erased))
    }

    // MARK: Without answers, and with the flag off

    @Test("Without answers nothing is said about them, and no file is created")
    func withoutAnswers() async throws {
        let actions = try await rig.makeActions(answers: false)
        #expect(!actions.answersAreThere)

        await deletion.deleteOnlyAccount(actions)

        #expect(deletion.summary == AccountDeletedModel(meals: .stayed))
        #expect(!rig.goal.fileExists)
        #expect(rig.snapshot.mark == nil)
        #expect(rig.goal.makeBook().needsQuestionnaire)
    }

    @Test("Flag desligada com arquivo antigo: a conta sai e o arquivo também", .tags(.acceptance), arguments: [
        DeletionScope.account, .accountAndMeals
    ])
    func flagOffWithOldFile(scope: DeletionScope) async throws {
        let actions = try await rig.makeActions(dailyGoal: false)
        #expect(actions.answersAreThere)

        await delete(scope, actions)

        #expect(!rig.goal.fileExists)
        #expect(deletion.summary.answers == .deleted)
        #expect(rig.snapshot.mark == nil)
    }

    @Test("Flag off and the old file does not go away: it says so")
    func flagOffFails() async throws {
        let actions = try await rig.makeActions(dailyGoal: false)
        rig.goal.disk.failsToRemove = true

        await deletion.deleteOnlyAccount(actions)

        #expect(deletion.summary.answers == .stillHere)
        #expect(rig.snapshot.mark == .account)
    }

    @Test("Flag off, file with only the decision to skip: it goes away without a word")
    func flagOffSkipped() async throws {
        try rig.goal.makeBook().save(.skipped)
        let actions = try await rig.makeActions(answers: false, dailyGoal: false)
        #expect(!actions.answersAreThere)

        await deletion.deleteOnlyAccount(actions)

        #expect(!rig.goal.fileExists)
        #expect(deletion.summary == AccountDeletedModel(meals: .stayed))
    }

    @Test("Flag off, never used: no file, no mark, not even in the middle")
    func flagOffNeverUsed() async throws {
        var actions = try await rig.makeActions(answers: false, dailyGoal: false)
        var markInTheMiddle: DeletionScope?
        let onlyAccount = actions.onlyAccount
        actions.onlyAccount = {
            markInTheMiddle = rig.marker.scope
            return await onlyAccount()
        }

        await deletion.deleteOnlyAccount(actions)

        #expect(markInTheMiddle == nil)
        #expect(rig.account.defaults.object(forKey: DeletionMarker.entry) == nil)
        #expect(!FileManager.default.fileExists(atPath: rig.goal.folder.path))
        #expect(deletion.summary == AccountDeletedModel(meals: .stayed))
    }

    // MARK: Texts

    @Test("The new texts only show with answers, and the choice is read when the person asks")
    func confirmationTexts() {
        for offer in [MealsDeletionOffer.none, .onlyPrato, .pratoAndHealth, .healthMayStay] {
            deletion.ask(offer: offer, mentionsAnswers: true)
            #expect(deletion.messageKey == offer.messageKey + ".goal")
            deletion.ask(offer: offer)
            #expect(deletion.messageKey == offer.messageKey)
        }
        #expect(AccountSectionModel.signOutMessageKey(mentionsAnswers: true) == "account.signOut.message.goal")
        #expect(AccountSectionModel.signOutMessageKey(mentionsAnswers: false) == "account.signOut.message")
    }

    private func delete(_ scope: DeletionScope, _ actions: AccountDeletionActions) async {
        switch scope {
        case .account: await deletion.deleteOnlyAccount(actions)
        case .accountAndMeals: await deletion.deleteAccountAndMeals(actions)
        }
    }
}
