import Foundation

/// Local counters of the questionnaire for Diagnostics. Live only on this iPhone, never sent anywhere.
/// Only how many times: never an answer, a goal or the reason for not having one (RN35).
@MainActor
final class GoalCounters {
    enum Event: String, CaseIterable {
        case seen
        case completed
        case skipped

        var entry: String { "goal.counters.\(rawValue)" }
    }

    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    func count(_ event: Event) -> Int {
        defaults.integer(forKey: event.entry)
    }

    func record(_ event: Event) {
        defaults.set(count(event) + 1, forKey: event.entry)
    }
}
