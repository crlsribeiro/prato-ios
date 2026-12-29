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

    /// With answers kept here, the text says that they leave too.
    func messageKey(mentionsAnswers: Bool) -> String {
        mentionsAnswers ? "\(messageKey).goal" : messageKey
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
    /// The answers of the questionnaire and the mark of an unfinished deletion. `nil`: as before both existed.
    var support: AccountDeletionSupport?

    var answersAreThere: Bool { support?.answers.areThere() ?? false }
}

extension AccountDeletionActions {
    /// `today` owns the meals; without it, only the account can be deleted.
    init(session: AccountSession, today: TodayViewModel?, support: AccountDeletionSupport? = nil) {
        self.init(onlyAccount: session.deleteAccount)
        self.support = support
        guard let today else { return }
        offer = { today.deletionOffer }
        accountAndMeals = { await session.deleteAccount(andMeals: today.deleteAllMeals) }
        finishInHealth = today.finishDeletingAllMeals
    }
}

extension AccountDeletionActions {
    /// The camera may be on screen, with the total of the day that has just been deleted.
    func afterMeals(_ refresh: @escaping () -> Void) -> Self {
        var copy = self
        copy.accountAndMeals = {
            let outcome = await accountAndMeals()
            refresh()
            return outcome
        }
        return copy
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
    private(set) var mentionsAnswers = false
    private(set) var summary = AccountDeletedModel(meals: .stayed)

    @ObservationIgnored private var isDeleting = false
    /// "Tentar de novo" repeats what the person chose, never more than that.
    @ObservationIgnored private var includesMeals = false
    /// Finishing one that the app closed in the middle: the steps at Apple are not repeated.
    @ObservationIgnored private let isResuming: Bool

    init(isResuming: Bool = false) {
        self.isResuming = isResuming
    }

    func ask(offer: MealsDeletionOffer = .none, mentionsAnswers: Bool = false) {
        self.offer = offer
        self.mentionsAnswers = mentionsAnswers
        isConfirming = true
    }

    var messageKey: String { offer.messageKey(mentionsAnswers: mentionsAnswers) }

    /// "Apagar só a conta": the account, then the answers. Never touches the meals.
    func deleteOnlyAccount(_ actions: AccountDeletionActions) async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        includesMeals = false
        let previousMark = actions.support?.begin(.account)
        if await actions.onlyAccount() {
            finish(.stayed, answers: eraseAnswers(actions))
        } else {
            nothingDeleted(actions, previousMark: previousMark)
        }
    }

    /// "Apagar conta e refeições": the account, the meals, the answers and Apple Health. The answers come after
    /// the meals so that "Nada foi apagado" is still true when the meals fail.
    /// The result shows right away; the Apple Health line follows.
    func deleteAccountAndMeals(_ actions: AccountDeletionActions) async {
        guard !isDeleting else { return }
        isDeleting = true
        includesMeals = true
        let previousMark = actions.support?.begin(.accountAndMeals)
        let outcome = await actions.accountAndMeals()
        isDeleting = false
        switch outcome {
        case .nothingDeleted:
            nothingDeleted(actions, previousMark: previousMark)
        case .onlyAccount:
            // The meals are still here, so the mark stays and the answers were not touched.
            finish(.couldNotDelete, answers: actions.answersAreThere ? .stillHere : .notMentioned)
        case .accountAndMeals:
            finish(.deleted(inHealth: nil), answers: eraseAnswers(actions))
            summary.meals = .deleted(inHealth: await actions.finishInHealth())
            // When finishing, the result was not shown if nothing seemed to be left.
            if isResuming, summary.warningIcon != nil { showsNextStep = true }
        }
    }

    func tryAgain(_ actions: AccountDeletionActions) async {
        if includesMeals {
            await deleteAccountAndMeals(actions)
        } else {
            await deleteOnlyAccount(actions)
        }
    }

    /// "Tentar de novo" in the result: only the answers, never the account or the meals again.
    /// `false`: they are still here.
    func tryAnswersAgain(_ actions: AccountDeletionActions) -> Bool {
        guard summary.answers == .stillHere, let support = actions.support else { return true }
        guard support.answers.erase() != .stillThere else { return false }
        summary.answers = .deleted
        if summary.meals != .couldNotDelete { support.marker.scope = nil }
        return true
    }

    /// The account, and the meals if they were asked for, already left.
    private func eraseAnswers(_ actions: AccountDeletionActions) -> AccountDeletedModel.Answers {
        guard let support = actions.support else { return .notMentioned }
        switch support.answers.erase() {
        case .nothingThere:
            support.marker.scope = nil
            return .notMentioned
        case .erased:
            support.marker.scope = nil
            return .deleted
        case .stillThere:
            // Only the answers are left: finishing later must not delete meals saved from now on.
            if support.marker.scope != nil { support.marker.scope = .account }
            return .stillHere
        }
    }

    private func nothingDeleted(_ actions: AccountDeletionActions, previousMark: DeletionScope?) {
        actions.support?.marker.scope = previousMark
        didFail = true
    }

    private func finish(_ meals: AccountDeletedModel.Meals, answers: AccountDeletedModel.Answers) {
        summary = AccountDeletedModel(meals: meals, answers: answers)
        showsNextStep = !isResuming || summary.leavesSomething
    }
}
