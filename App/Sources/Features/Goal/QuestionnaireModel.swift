import Core
import Foundation
import Observation

/// "O que você busca?" The first two lead to the questions; tracking ends there (RN3).
enum ObjectiveChoice: String, CaseIterable {
    case lose
    case track
    case keep
}

/// "Alguma destas é a sua situação?" Only in memory: which one it was is never saved (RN8).
enum HealthAnswer: String, CaseIterable {
    case noneOfThem
    case pregnancy
    case condition
    case undisclosed
}

/// The answers while the person goes through the questionnaire. They live only here until "Começar".
@MainActor
@Observable
final class QuestionnaireModel {
    /// The screens after the objective.
    enum Step: Hashable {
        case consent
        case measures
        case routine
        case health
        case result
    }

    enum Purpose {
        case first
        /// Opened by the person in Settings: filled in, and leaving keeps what was there.
        case redo
    }

    var path: [Step] = [] {
        // The warning belongs to the screen where it happened.
        didSet { if path != oldValue { didFailToSave = false } }
    }

    var form: MeasuresForm {
        didSet { if !form.isEmpty { measuresWereCleared = false } }
    }

    /// A health answer emptied the measures, and nothing was filled in since then. Only what happened to the
    /// fields: never which answer it was, and never saved.
    private(set) var measuresWereCleared = false
    private(set) var objective: ObjectiveChoice?
    private(set) var activity: ActivityLevel?
    private(set) var health: HealthAnswer?
    /// Nothing was saved, and the person needs to know.
    var didFailToSave = false
    /// Goes up each time, also when trying again fails.
    private(set) var failedSaves = 0

    /// Answered, skipped or left: the screen goes away.
    private(set) var hasFinished = false

    let purpose: Purpose

    @ObservationIgnored private let book: GoalBook
    @ObservationIgnored private let onFinish: () -> Void
    @ObservationIgnored private var hasConsent: Bool

    init(
        book: GoalBook,
        purpose: Purpose = .first,
        decimalSeparator: String = Locale.current.decimalSeparator ?? ".",
        onFinish: @escaping () -> Void = {}
    ) {
        self.book = book
        self.purpose = purpose
        self.onFinish = onFinish
        let saved = purpose == .redo ? book.savedAnswers : nil
        form = saved.map { MeasuresForm($0.body, decimalSeparator: decimalSeparator) } ?? MeasuresForm()
        activity = saved?.activity
        if case let .decided(record) = book.state, purpose == .redo {
            hasConsent = record.consentedOn != nil
            objective = record.status == .tracking ? .track : saved.map { $0.objective == .lose ? .lose : .keep }
        } else {
            hasConsent = false
        }
    }

    /// What "Começar" saves. `nil` while an answer is missing.
    var outcome: QuestionnaireOutcome? {
        let goal: GoalObjective
        switch objective {
        case nil: return nil
        case .track: return .tracking
        case .lose: goal = .lose
        case .keep: goal = .keep
        }
        if form.isMinor { return .withheld }
        guard let health else { return nil }
        guard health == .noneOfThem else { return .withheld }
        guard let body = form.body, let activity else { return nil }
        return .answered(QuestionnaireAnswers(objective: goal, body: body, activity: activity))
    }

    /// What the last screen shows, with the numbers of `GoalCalculator`. `nil` while an answer is missing.
    var result: GoalResult? {
        switch outcome {
        case let .answered(answers):
            GoalCalculator.result(objective: answers.objective, body: answers.body, activity: answers.activity)
        case .withheld: form.isMinor ? GoalCalculator.minor : GoalCalculator.health
        case nil, .skipped, .tracking: nil
        }
    }

    /// A goal is already saved, or may be: leaving without saving does not remove it.
    var keepsSavedGoal: Bool {
        book.savedAnswers != nil || book.state == .unreadable
    }

    // MARK: Answers

    func choose(_ objective: ObjectiveChoice) {
        self.objective = objective
    }

    func choose(_ activity: ActivityLevel) {
        self.activity = activity
    }

    /// Any situation discards the measures right away: no calculation will use them.
    func choose(_ health: HealthAnswer) {
        self.health = health
        discardMeasuresIfNotNeeded()
    }

    // MARK: Going on

    func continueFromObjective() {
        switch objective {
        case nil: return
        case .track: start()
        case .lose, .keep: path = [hasConsent ? .measures : .consent]
        }
    }

    /// Replaces the consent, so that going back does not ask again.
    func acceptConsent() {
        hasConsent = true
        path = [.measures]
    }

    /// The same as skipping (RN4).
    func declineConsent() {
        skip()
    }

    /// Returns the field to fix, or `nil` when it went on.
    func continueFromMeasures() -> MeasuresForm.Field? {
        if let field = form.check() { return field }
        path = [.measures, form.isMinor ? .result : .routine]
        return nil
    }

    func continueFromRoutine() {
        guard activity != nil else { return }
        path = [.measures, .routine, .health]
    }

    func continueFromHealth() {
        guard health != nil else { return }
        discardMeasuresIfNotNeeded()
        // A situation marked by mistake emptied the measures: they are asked again.
        path = outcome == nil ? [.measures] : [.measures, .routine, .health, .result]
    }

    // MARK: Ending

    /// "Começar": the only moment that writes the answers, all at once.
    func start() {
        guard !hasFinished, let outcome else { return }
        do {
            try book.save(outcome)
            didFailToSave = false
            finish()
        } catch {
            // Tracking has nothing to lose, so it goes on and the question comes back in the next launch.
            // When answering again, the old answers are still in use and the person has to know.
            if outcome == .tracking, purpose == .first {
                book.dismissQuestionnaire()
                finish()
            } else {
                didFailToSave = true
                failedSaves += 1
            }
        }
    }

    /// Out of the warning without saving. Without a goal from before, the question comes back in the next launch.
    func leaveWithoutSaving() {
        guard !hasFinished else { return }
        book.dismissQuestionnaire()
        finish()
    }

    /// "Pular", or "Cancelar" when answering again: then nothing changes.
    func skip() {
        guard !hasFinished else { return }
        if purpose == .first, (try? book.save(.skipped)) == nil {
            book.dismissQuestionnaire()
        }
        finish()
    }

    private func finish() {
        hasFinished = true
        onFinish()
    }

    private func discardMeasuresIfNotNeeded() {
        guard let health, health != .noneOfThem, !form.isEmpty else { return }
        form = MeasuresForm()
        measuresWereCleared = true
    }
}
