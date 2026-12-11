import Core
import Foundation
import Testing
@testable import Prato

/// Local counters and the "No Apple Saúde" count, kept in UserDefaults (RN9, RN19).
@MainActor
@Suite("Health sync preferences")
struct HealthSyncPreferencesTests {
    @Test("Everything starts at zero")
    func startsEmpty() {
        let preferences = HealthSyncPreferences(defaults: TestDefaults.make())

        #expect(preferences.counters == HealthCounters())
        #expect(preferences.confirmationsShown == 0)
    }

    @Test("Counters are kept between launches")
    func countersPersist() {
        let defaults = TestDefaults.make()
        let preferences = HealthSyncPreferences(defaults: defaults)

        preferences.increment(\.granted)
        preferences.increment(\.written)
        preferences.increment(\.written)
        preferences.increment(\.writeFailed)
        preferences.increment(\.deleted)
        preferences.increment(\.denied)
        preferences.increment(\.backfilled)

        let reopened = HealthSyncPreferences(defaults: defaults)
        let expected = HealthCounters(granted: 1, denied: 1, written: 2, writeFailed: 1, deleted: 1, backfilled: 1)
        #expect(reopened.counters == expected)
    }

    @Test("The heart count stops at 3")
    func confirmationsStopAtThree() {
        let defaults = TestDefaults.make()
        let preferences = HealthSyncPreferences(defaults: defaults)

        for _ in 0..<5 {
            preferences.confirmationShown()
        }

        #expect(HealthSyncPreferences(defaults: defaults).confirmationsShown == 3)
    }

    @Test("Keys live under health.*")
    func keysArePrefixed() {
        let defaults = TestDefaults.make()
        let preferences = HealthSyncPreferences(defaults: defaults)

        preferences.increment(\.written)
        preferences.confirmationShown()

        #expect(defaults.integer(forKey: "health.counters.written") == 1)
        #expect(defaults.integer(forKey: "health.confirmationsShown") == 1)
    }
}
