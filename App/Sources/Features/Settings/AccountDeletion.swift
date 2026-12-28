import Core
import Observation

/// What the account session could delete.
enum AccountDeletionOutcome: Equatable {
    /// The account and the meals are as before.
    case nothingDeleted
    /// The meals could not be deleted, and the account could not be put back.
    case onlyAccount
    case accountAndMeals
}

/// What the confirmation offers besides the account, and what it says about Apple Health.
enum MealsDeletionOffer: Equatable {
    /// No meals: "Apagar conta" only, as in slice 1.
    case none
    case onlyPrato
    case pratoAndHealth
    /// Without permission for everything, what Prato wrote may stay there.
    case healthMayStay

    var messageKey: String {
        switch self {
        case .none: "account.delete.message"
        case .onlyPrato: "account.delete.withMeals.message.onlyPrato"
        case .pratoAndHealth: "account.delete.withMeals.message"
        case .healthMayStay: "account.delete.withMeals.message.healthStays"
        }
    }
}

/// The two ways to delete, as Settings hands them to the confirmation.
@MainActor
struct AccountDeletionActions {
    var offer: () -> MealsDeletionOffer = { .none }
    /// `false`: nothing was deleted.
    var onlyAccount: () async -> Bool
    var accountAndMeals: () async -> AccountDeletionOutcome = { .nothingDeleted }
    /// After the meals left Prato: what happened in Apple Health.
    var finishInHealth: () async -> HealthSyncCoordinator.DeleteAllOutcome = { .nothingThere }
}

extension AccountDeletionActions {
    /// `today` owns the meals; without it, only the account can be deleted.
    init(session: AccountSession, today: TodayViewModel?) {
        self.init(onlyAccount: session.deleteAccount)
        guard let today else { return }
        offer = { today.deletionOffer }
        accountAndMeals = { await session.deleteAccount(andMeals: today.deleteAllMeals) }
        finishInHealth = today.finishDeletingAllMeals
    }
}

/// The steps of "Apagar conta": ask, delete, then show what is left to do at Apple.
/// Lives in Settings, because the account rows leave the screen as soon as the account is gone.
@MainActor
@Observable
final class AccountDeletion {
    var isConfirming = false
    var didFail = false
    /// "Conta apagada do Prato", with the step that only the person can do (RN12).
    var showsNextStep = false
    /// Read when the person asks, so the text does not change under the finger.
    private(set) var offer = MealsDeletionOffer.none
    private(set) var summary = AccountDeletedModel(meals: .stayed)

    @ObservationIgnored private var isDeleting = false
    /// "Tentar de novo" repeats what the person chose, never more than that.
    @ObservationIgnored private var includesMeals = false

    func ask(offer: MealsDeletionOffer = .none) {
        self.offer = offer
        isConfirming = true
    }

    /// "Apagar só a conta". Never touches the meals.
    func deleteOnlyAccount(_ actions: AccountDeletionActions) async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        includesMeals = false
        if await actions.onlyAccount() {
            finish(.stayed)
        } else {
            didFail = true
        }
    }

    /// "Apagar conta e refeições". The result shows right away; the Apple Health line follows.
    func deleteAccountAndMeals(_ actions: AccountDeletionActions) async {
        guard !isDeleting else { return }
        isDeleting = true
        includesMeals = true
        let outcome = await actions.accountAndMeals()
        isDeleting = false
        switch outcome {
        case .nothingDeleted:
            didFail = true
        case .onlyAccount:
            finish(.couldNotDelete)
        case .accountAndMeals:
            finish(.deleted(inHealth: nil))
            summary = AccountDeletedModel(meals: .deleted(inHealth: await actions.finishInHealth()))
        }
    }

    func tryAgain(_ actions: AccountDeletionActions) async {
        if includesMeals {
            await deleteAccountAndMeals(actions)
        } else {
            await deleteOnlyAccount(actions)
        }
    }

    private func finish(_ meals: AccountDeletedModel.Meals) {
        summary = AccountDeletedModel(meals: meals)
        showsNextStep = true
    }
}
