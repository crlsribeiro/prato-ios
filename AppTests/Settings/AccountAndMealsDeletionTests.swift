import Core
import Foundation
import Testing
@testable import Prato

/// "Apagar conta e refeições" (login, PR 2b), from the confirmation to the last text, with every failure.
@MainActor
@Suite("Settings · Delete account and meals")
struct AccountAndMealsDeletionTests {
    private let account = AccountTestRig()
    private let health = HealthTestRig()
    private let deletion = AccountDeletion()

    // MARK: Scenarios

    @Test("Apagar conta e refeições: conta, 12 refeições e Apple Saúde ficam sem nada", .tags(.acceptance))
    func everythingLeaves() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 12)
        let actions = AccountDeletionActions(session: session, today: today)

        deletion.ask(offer: actions.offer())
        #expect(deletion.offer == .pratoAndHealth)
        await deletion.deleteAccountAndMeals(actions)

        #expect(session.state == .signedOut)
        #expect(account.store.item == nil)
        #expect(account.preferences.counters.deleted == 1)
        #expect(health.repository.saved.isEmpty)
        #expect(health.store.meals.isEmpty)
        #expect(deletion.showsNextStep)
        #expect(deletion.summary.meals == .deleted(inHealth: .deleted))
        #expect(today.state == .empty)
        #expect(today.todayTotal() == nil)
    }

    @Test("Apple Saúde não apaga na hora: some do Prato, avisa e tenta depois", .tags(.acceptance))
    func healthFailsForNow() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 3)
        health.store.deleteError = .failed

        await deletion.deleteAccountAndMeals(AccountDeletionActions(session: session, today: today))

        #expect(health.repository.saved.isEmpty)
        #expect(deletion.summary.mealsKey == "account.deleted.healthPending")
        #expect(health.preferences.pendingDeletions.count == 3)

        health.store.deleteError = nil
        await health.makeCoordinator().appBecameActive()
        #expect(health.store.meals.isEmpty)
    }

    @Test("Apagar só a conta: nenhuma refeição sai, nem do Apple Saúde", .tags(.acceptance))
    func onlyAccount() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 12)

        await deletion.deleteOnlyAccount(AccountDeletionActions(session: session, today: today))

        #expect(session.state == .signedOut)
        #expect(health.repository.saved.count == 12)
        #expect(health.store.meals.count == 12)
        #expect(health.store.deleteRequests == 0)
        #expect(health.preferences.pendingDeletions.isEmpty)
        #expect(deletion.summary.meals == .stayed)
    }

    @Test("A camada Hoje e a pílula da câmera ficam zeradas depois de apagar", .tags(.acceptance))
    func cameraPill() async throws {
        let today = try await makeToday(syncedMeals: 2)
        let plate = PlateTestRig()
        let router = AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: today,
            makePlate: { _ in plate.makeViewModel() }
        )
        #expect(router.todayTotal != nil)
        router.openToday()

        try today.deleteAllMeals()
        router.openCamera()

        #expect(router.todayTotal == nil)
    }

    // MARK: A failure at each step

    @Test("The Keychain does not delete: nothing changes, and trying again deletes both")
    func keychainFails() async throws {
        let session = await account.makeSignedInSession()
        let actions = AccountDeletionActions(session: session, today: try await makeToday(syncedMeals: 2))
        account.store.failsToDelete = true

        await deletion.deleteAccountAndMeals(actions)

        #expect(deletion.didFail)
        #expect(!deletion.showsNextStep)
        #expect(session.state == .signedIn(as: "Ana"))
        #expect(health.repository.saved.count == 2)
        #expect(health.preferences.pendingDeletions.isEmpty)

        account.store.failsToDelete = false
        deletion.didFail = false
        await deletion.tryAgain(actions)

        #expect(session.state == .signedOut)
        #expect(health.repository.saved.isEmpty)
    }

    @Test("The meals are not deleted: the account comes back as it was")
    func mealsFail() async throws {
        let session = await account.makeSignedInSession()
        let before = account.store.item
        let today = try await makeToday(syncedMeals: 2)
        health.repository.failsToDelete = true

        await deletion.deleteAccountAndMeals(AccountDeletionActions(session: session, today: today))

        #expect(deletion.didFail)
        #expect(!deletion.showsNextStep)
        #expect(session.state == .signedIn(as: "Ana"))
        #expect(account.store.item == before)
        #expect(account.preferences.counters.deleted == 0)
        #expect(health.repository.saved.count == 2)
        #expect(health.store.meals.count == 2)
        #expect(health.preferences.pendingDeletions.isEmpty)
    }

    @Test("Neither the meals are deleted nor the account comes back: it says exactly that")
    func mealsAndPutBackFail() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 2)
        health.repository.failsToDelete = true
        account.store.failsToSave = true

        await deletion.deleteAccountAndMeals(AccountDeletionActions(session: session, today: today))

        #expect(!deletion.didFail)
        #expect(deletion.showsNextStep)
        #expect(deletion.summary.titleKey == "account.deleted.title")
        #expect(deletion.summary.mealsKey == "account.deleted.mealsFailed")
        #expect(session.state == .signedOut)
        #expect(health.repository.saved.count == 2)
    }

    @Test("Trying again after failing with only the account never deletes the meals")
    func tryAgainKeepsTheChoice() async throws {
        let session = await account.makeSignedInSession()
        let actions = AccountDeletionActions(session: session, today: try await makeToday(syncedMeals: 2))
        account.store.failsToDelete = true
        await deletion.deleteOnlyAccount(actions)
        account.store.failsToDelete = false

        await deletion.tryAgain(actions)

        #expect(session.state == .signedOut)
        #expect(health.repository.saved.count == 2)
        #expect(deletion.summary.meals == .stayed)
    }

    @Test("Without permission in Apple Health, the confirmation and the result say that it may stay")
    func withoutPermission() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 2)
        health.store.currentAccess = .denied
        health.store.deleteError = .notAuthorized
        await today.health?.appBecameActive()
        let actions = AccountDeletionActions(session: session, today: today)
        #expect(actions.offer() == .healthMayStay)

        await deletion.deleteAccountAndMeals(actions)

        #expect(health.repository.saved.isEmpty)
        #expect(deletion.summary.mealsKey == "account.deleted.healthMayStay")
    }

    @Test("The result shows before Apple Health answers")
    func resultDoesNotWait() async throws {
        let session = await account.makeSignedInSession()
        let today = try await makeToday(syncedMeals: 1)
        var actions = AccountDeletionActions(session: session, today: today)
        var whileWorking: AccountDeletedModel?
        actions.finishInHealth = {
            #expect(deletion.showsNextStep)
            whileWorking = deletion.summary
            return .deleted
        }

        await deletion.deleteAccountAndMeals(actions)

        #expect(whileWorking?.isWorking == true)
        #expect(!deletion.summary.isWorking)
    }

    @Test("The access was removed during the deletion: no card saying that the meals stayed")
    func revokedMeanwhile() async throws {
        let session = await account.makeSignedInSession()
        account.authorizer.status = .revoked
        await account.postRevocation(to: session)
        #expect(session.showsEndedNotice)
        let today = try await makeToday(syncedMeals: 1)

        let outcome = await session.deleteAccount(andMeals: today.deleteAllMeals)

        #expect(outcome == .accountAndMeals)
        #expect(!session.showsEndedNotice)
        #expect(health.repository.saved.isEmpty)
    }

    // MARK: What is offered

    @Test("Without meals only the account is offered, as before")
    func noMeals() async throws {
        let today = try await makeToday(syncedMeals: 0)

        #expect(today.deletionOffer == .none)
        #expect(MealsDeletionOffer.none.messageKey == "account.delete.message")
    }

    @Test("Meals that never went to Apple Health: the text does not mention it")
    func onlyInPrato() async throws {
        _ = try health.skippedMeal(daysAgo: 1)
        #expect(try await makeToday(syncedMeals: 0).deletionOffer == .onlyPrato)

        let withoutHealth = TodayViewModel(repository: health.repository)
        #expect(withoutHealth.deletionOffer == .onlyPrato)
        try withoutHealth.deleteAllMeals()
        #expect(health.repository.saved.isEmpty)
        #expect(await withoutHealth.finishDeletingAllMeals() == .nothingThere)
    }

    @Test("In the temporary store the meals on disk are out of reach: not offered, and refused")
    func temporaryStore() throws {
        try health.repository.save(health.lunch())
        let today = TodayViewModel(repository: health.repository, storageIsTemporary: true)

        #expect(today.deletionOffer == .none)
        #expect(throws: AppError.storageFailed) { try today.deleteAllMeals() }
        #expect(health.repository.saved.count == 1)
    }

    @Test("Undo window open: the toast goes away and the meal is never written")
    func undoWindowOpen() async throws {
        let today = try await makeToday(syncedMeals: 0)
        let lunch = health.lunch()
        try health.repository.save(lunch)
        today.mealSaved(lunch)
        await today.saveFlow?.value
        #expect(today.toast != nil)

        try today.deleteAllMeals()

        #expect(today.toast == nil)
        health.clock.advance(by: 60)
        await today.closeUndoWindowIfExpired()
        #expect(health.store.saveCalls.isEmpty)
        #expect(await today.finishDeletingAllMeals() == .nothingThere)
    }

    // MARK: Helpers

    /// The day list over the test repository, with `syncedMeals` also in Apple Health.
    private func makeToday(syncedMeals: Int) async throws -> TodayViewModel {
        let coordinator = health.makeCoordinator()
        for index in 0..<syncedMeals {
            let meal = health.lunch(minutesLater: -Double(index))
            _ = try await health.confirm(meal, with: coordinator)
            _ = await coordinator.undoWindowClosed(for: meal)
        }
        let clock = health.clock
        return TodayViewModel(
            repository: health.repository,
            health: coordinator,
            now: { clock.now },
            calendar: { [value = health.calendar] in value },
            sleep: { _ in }
        )
    }
}

/// What the person reads in the confirmation and in the result.
@MainActor
@Suite("Settings · Delete account and meals · Texts")
struct AccountAndMealsTextsTests {
    @Test("Each result has its text and its sign", arguments: [
        (AccountDeletedModel.Meals.stayed, "account.deleted.mealsStay", String?.none),
        (.deleted(inHealth: nil), "account.deleted.healthWorking", nil),
        (.deleted(inHealth: .nothingThere), "account.deleted.withMeals.onlyPrato", nil),
        (.deleted(inHealth: .deleted), "account.deleted.withMeals.body", nil),
        (.deleted(inHealth: .queued), "account.deleted.healthPending", "arrow.clockwise.heart"),
        (.deleted(inHealth: .mayStay), "account.deleted.healthMayStay", "heart.slash"),
        (.couldNotDelete, "account.deleted.mealsFailed", "exclamationmark.triangle")
    ])
    func summary(meals: AccountDeletedModel.Meals, key: String, icon: String?) {
        let model = AccountDeletedModel(meals: meals)

        #expect(model.mealsKey == key)
        #expect(model.warningIcon == icon)
    }

    @Test("The confirmation quotes the two buttons exactly and says what stays", arguments: ["pt-BR", "en"])
    func confirmationTexts(language: String) throws {
        let onlyAccount = try CatalogText.value("account.delete.onlyAccount", language: language)
        let withMeals = try CatalogText.value("account.delete.withMeals", language: language)

        for offer in [MealsDeletionOffer.onlyPrato, .pratoAndHealth, .healthMayStay] {
            let message = try CatalogText.value(offer.messageKey, language: language)
            #expect(message.contains("“\(onlyAccount)”"))
            #expect(message.contains("“\(withMeals)”"))
            let mentionsHealth = message.contains(language == "en" ? "Apple Health" : "Apple Saúde")
            #expect(mentionsHealth == (offer != .onlyPrato))
        }
    }

    @Test("Texts of the result in Portuguese and English", arguments: [
        ("account.delete.onlyAccount", "Apagar só a conta", "Delete Account Only"),
        ("account.delete.withMeals", "Apagar conta e refeições", "Delete Account and Meals"),
        ("account.deleted.withMeals.title", "Conta e refeições apagadas", "Account and meals deleted"),
        (
            "account.deleted.withMeals.body",
            "As refeições saíram deste iPhone e do Apple Saúde.",
            "Your meals left this iPhone and Apple Health."
        ),
        (
            "account.deleted.healthPending",
            "Não consegui apagar no Apple Saúde agora; tento de novo depois.",
            "I couldn't delete from Apple Health now; I'll try again later."
        )
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
