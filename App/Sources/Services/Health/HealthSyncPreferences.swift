import Core
import Foundation

/// Apple Health values kept outside the meal store, in `UserDefaults` under `health.*` (H7).
/// Already covered by the privacy manifest (`CA92.1`). Reinstalling the app resets them.
@MainActor
final class HealthSyncPreferences {
    private let defaults: UserDefaults

    private static let confirmationsShownEntry = "health.confirmationsShown"
    private static let pendingDeletionsEntry = "health.pendingDeletions"
    private static let lastKnownAccessEntry = "health.lastKnownAccess"
    private static let backfillDueEntry = "health.backfillDue"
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

    func increment(_ counter: WritableKeyPath<HealthCounters, Int>, by amount: Int = 1) {
        guard let entry = Self.counterEntries.first(where: { $0.0 == counter })?.1 else { return }
        defaults.set(defaults.integer(forKey: entry) + amount, forKey: entry)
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

    // MARK: Turning Apple Health back on (2c)

    /// What Apple Health answered last, kept between launches to notice denied → on.
    var lastKnownAccess: HealthAccess? {
        get { HealthAccess(storedValue: defaults.string(forKey: Self.lastKnownAccessEntry)) }
        set { defaults.set(newValue?.storedValue, forKey: Self.lastKnownAccessEntry) }
    }

    /// The change was noticed and the week is not completed yet (survives a relaunch).
    var backfillDue: Bool {
        get { defaults.bool(forKey: Self.backfillDueEntry) }
        set { defaults.set(newValue, forKey: Self.backfillDueEntry) }
    }

    // MARK: Deletions to retry (RN14)

    /// Meals deleted in Prato that Apple Health still has because of a temporary failure.
    var pendingDeletions: [UUID] {
        (defaults.stringArray(forKey: Self.pendingDeletionsEntry) ?? []).compactMap(UUID.init(uuidString:))
    }

    func enqueueDeletion(_ id: UUID) {
        enqueueDeletions([id])
    }

    /// In one write, keeping the order and without repeating ids.
    func enqueueDeletions(_ ids: [UUID]) {
        let queued = pendingDeletions
        var known = Set(queued)
        let new = ids.filter { known.insert($0).inserted }
        guard !new.isEmpty else { return }
        storeDeletions(queued + new)
    }

    func removeDeletions(_ ids: [UUID]) {
        guard !ids.isEmpty else { return }
        let removed = Set(ids)
        storeDeletions(pendingDeletions.filter { !removed.contains($0) })
    }

    private func storeDeletions(_ ids: [UUID]) {
        defaults.set(ids.map(\.uuidString), forKey: Self.pendingDeletionsEntry)
    }
}
