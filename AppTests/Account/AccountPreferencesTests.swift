import Core
import Foundation
import Testing
@testable import Prato

/// Account values outside the Keychain: never the name nor the identifier.
@MainActor
@Suite("Account preferences")
struct AccountPreferencesTests {
    private let defaults = TestDefaults.make()

    @Test("A new installation has not decided, not spoken and has every counter at zero")
    func startsEmpty() {
        let preferences = AccountPreferences(defaults: defaults)

        #expect(!preferences.entryDecided)
        #expect(preferences.lastAutomaticSpeechAt == nil)
        #expect(preferences.counters == LoginCounters())
    }

    @Test("The installation id is created once and kept between launches (RN14)")
    func installIDIsStable() {
        let first = AccountPreferences(defaults: defaults).installID

        #expect(AccountPreferences(defaults: defaults).installID == first)
        #expect(AccountPreferences(defaults: TestDefaults.make()).installID != first)
    }

    @Test("Renewing the installation id makes the old one invalid")
    func renewInstallID() {
        let preferences = AccountPreferences(defaults: defaults)
        let old = preferences.installID

        preferences.renewInstallID()

        #expect(preferences.installID != old)
    }

    @Test("Decision and last speech are kept between launches")
    func valuesPersist() {
        let spoken = Date(timeIntervalSince1970: 1_798_400_000)
        let preferences = AccountPreferences(defaults: defaults)

        preferences.entryDecided = true
        preferences.lastAutomaticSpeechAt = spoken

        let reopened = AccountPreferences(defaults: defaults)
        #expect(reopened.entryDecided)
        #expect(reopened.lastAutomaticSpeechAt == spoken)
    }

    @Test("Each counter has its own entry")
    func countersPersist() {
        let preferences = AccountPreferences(defaults: defaults)

        preferences.increment(\.seen)
        preferences.increment(\.signedIn)
        preferences.increment(\.skipped)
        preferences.increment(\.skipped)
        preferences.increment(\.canceled)
        preferences.increment(\.failed)
        preferences.increment(\.signedOut)
        preferences.increment(\.deleted)

        #expect(AccountPreferences(defaults: defaults).counters == LoginCounters(
            seen: 1, signedIn: 1, skipped: 2, canceled: 1, failed: 1, signedOut: 1, deleted: 1
        ))
    }

    @Test("Keys live under account.*")
    func keysArePrefixed() {
        let preferences = AccountPreferences(defaults: defaults)

        preferences.entryDecided = true
        preferences.increment(\.signedIn)
        _ = preferences.installID

        #expect(defaults.bool(forKey: "account.entryDecided"))
        #expect(defaults.integer(forKey: "account.counters.signedIn") == 1)
        #expect(defaults.string(forKey: "account.installID") == preferences.installID.uuidString)
    }
}
