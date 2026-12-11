import Core
import Foundation

/// Apple Health values kept outside the meal store, in `UserDefaults` under `health.*` (H7).
/// Already covered by the privacy manifest (`CA92.1`). Reinstalling the app resets them.
@MainActor
final class HealthSyncPreferences {
    private let defaults: UserDefaults

    private static let confirmationsShownEntry = "health.confirmationsShown"
    private static let counterEntries: [(WritableKeyPath<HealthCounters, Int>, String)] = [
        (\.granted, "health.counters.granted"),
        (\.denied, "health.counters.denied"),
        (\.written, "health.counters.written"),
        (\.writeFailed, "health.counters.writeFailed"),
        (\.deleted, "health.counters.deleted"),
        (\.backfilled, "health.counters.backfilled")
    ]

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// Local counters for Diagnostics (RN19). Never sent anywhere.
    var counters: HealthCounters {
        var counters = HealthCounters()
        for (keyPath, entry) in Self.counterEntries {
            counters[keyPath: keyPath] = defaults.integer(forKey: entry)
        }
        return counters
    }

    func increment(_ counter: WritableKeyPath<HealthCounters, Int>) {
        guard let entry = Self.counterEntries.first(where: { $0.0 == counter })?.1 else { return }
        defaults.set(defaults.integer(forKey: entry) + 1, forKey: entry)
    }

    /// How many times "No Apple Saúde" was actually seen (RN9, design gap 6).
    var confirmationsShown: Int {
        defaults.integer(forKey: Self.confirmationsShownEntry)
    }

    /// Stops counting at the limit; nothing changes after that.
    func confirmationShown() {
        guard confirmationsShown < HealthToastPolicy.maxConfirmations else { return }
        defaults.set(confirmationsShown + 1, forKey: Self.confirmationsShownEntry)
    }
}
