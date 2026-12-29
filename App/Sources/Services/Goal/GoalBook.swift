import Core
import Foundation
import Observation

/// What the questionnaire asks for a goal, with the age of today.
struct QuestionnaireAnswers: Equatable, Sendable {
    var objective: GoalObjective
    var body: BodyMeasures
    var activity: ActivityLevel
}

/// How the questionnaire ended.
enum QuestionnaireOutcome: Equatable, Sendable {
    /// "Pular", or no consent.
    case skipped
    /// "Acompanhar o que como".
    case tracking
    /// Under 18 or a health answer: never which one.
    case withheld
    case answered(QuestionnaireAnswers)
}

/// The answers and the goal of this iPhone. `nil` in the app when the `dailyGoal` flag is off (G5).
@MainActor
@Observable
final class GoalBook {
    enum State: Equatable {
        /// Nothing decided yet: the questionnaire shows.
        case undecided
        /// The file is there but does not open now. Never the same as `undecided`, and never written over
        /// without the person asking.
        case unreadable
        case decided(GoalRecord)
    }

    private(set) var state = State.unreadable
    /// Went on without saving. Only until the app closes.
    private var isDismissed = false

    @ObservationIgnored private let store: any GoalStoring
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let timeZone: () -> TimeZone

    /// Reads the file right away: the first screen depends on it (G4).
    init(
        store: any GoalStoring,
        now: @escaping () -> Date = Date.init,
        timeZone: @escaping () -> TimeZone = { .autoupdatingCurrent }
    ) {
        self.store = store
        self.now = now
        self.timeZone = timeZone
        refresh()
    }

    // MARK: Reading

    var needsQuestionnaire: Bool {
        state == .undecided && !isDismissed
    }

    /// To answer again, with the age of today.
    var savedAnswers: QuestionnaireAnswers? {
        guard case let .answered(answers) = record?.status else { return nil }
        return QuestionnaireAnswers(
            objective: answers.objective,
            body: answers.body(on: today),
            activity: answers.activity
        )
    }

    /// Something to delete or to mention when deleting. An unreadable file may have answers: it counts.
    var holdsAnswers: Bool {
        switch state {
        case .undecided: false
        case .unreadable: true
        case let .decided(record): record.holdsAnswers
        }
    }

    func targets(on day: Date) -> GoalPeriod? {
        record?.period(on: LocalDay(day, in: timeZone()), today: today)
    }

    /// At launch, on return and on a new day: reads what could not be read, and moves the age and the goal.
    /// If the new goal cannot be saved, the old one stays until the next time.
    func refresh() {
        if state == .unreadable { load() }
        guard let updated = record?.refreshed(on: today), (try? store.save(updated)) != nil else { return }
        state = .decided(updated)
    }

    // MARK: Changing

    /// All or nothing: when it throws, the old answers are still the ones in use.
    func save(_ outcome: QuestionnaireOutcome) throws {
        // It may open now, and then the past days keep their goal.
        if state == .unreadable { load() }
        let new = GoalRecord.saving(
            status(for: outcome),
            consentedOn: consent(for: outcome),
            after: record,
            on: today
        )
        try store.save(new)
        state = .decided(new)
    }

    /// "Seguir sem meta", or a "Pular" that was not saved: the question comes back in the next launch.
    func dismissQuestionnaire() {
        isDismissed = true
    }

    /// Throws only when the old answers are still on this iPhone. The meals are never touched.
    func erase() throws {
        try store.erase()
        state = .decided(.erased)
    }

    // MARK: Helpers

    private var today: LocalDay {
        LocalDay(now(), in: timeZone())
    }

    private var record: GoalRecord? {
        guard case let .decided(record) = state else { return nil }
        return record
    }

    private func load() {
        do {
            state = try store.load().map(State.decided) ?? .undecided
        } catch {
            state = .unreadable
        }
    }

    private func status(for outcome: QuestionnaireOutcome) -> GoalRecord.Status {
        switch outcome {
        case .skipped: .skipped
        case .tracking: .tracking
        case .withheld: .withheld
        case let .answered(answers):
            .answered(GoalAnswers(
                objective: answers.objective,
                body: answers.body,
                activity: answers.activity,
                after: previousAnswers,
                on: today
            ))
        }
    }

    private var previousAnswers: GoalAnswers? {
        guard case let .answered(answers) = record?.status else { return nil }
        return answers
    }

    /// Without measures or health answers there is nothing to consent to. The first consent is kept.
    private func consent(for outcome: QuestionnaireOutcome) -> LocalDay? {
        switch outcome {
        case .skipped, .tracking: nil
        case .withheld, .answered: record?.consentedOn ?? today
        }
    }
}

extension GoalRecord {
    /// More than "decided": an answer, or the goal of a past day.
    var holdsAnswers: Bool {
        status != .skipped || periods.contains { $0.kcal != nil || $0.waterMl != nil }
    }
}
