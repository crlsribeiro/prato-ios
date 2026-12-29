import Foundation

/// Local counters of the home for Diagnostics. Live only on this iPhone, never sent anywhere.
@MainActor
final class HomeCounters {
    enum Event: String, CaseIterable {
        case opened
        case camera

        var entry: String { "home.counters.\(rawValue)" }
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
