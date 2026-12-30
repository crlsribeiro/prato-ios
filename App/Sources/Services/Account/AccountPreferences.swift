import Core
import Foundation

/// Account values kept in `UserDefaults` under `account.*`: never the name nor the Apple identifier.
/// Already covered by the privacy manifest (`CA92.1`). Reinstalling the app resets them.
@MainActor
final class AccountPreferences {
    private let defaults: UserDefaults

    private static let installIDEntry = "account.installID"
    private static let entryDecidedEntry = "account.entryDecided"
    private static let lastAutomaticSpeechEntry = "account.lastAutomaticSpeechAt"
    private static let counterEntries: [(WritableKeyPath<LoginCounters, Int>, String)] = [
        (\.seen, "account.counters.seen"),
        (\.signedIn, "account.counters.signedIn"),
        (\.skipped, "account.counters.skipped"),
        (\.canceled, "account.counters.canceled"),
        (\.failed, "account.counters.failed"),
        (\.signedOut, "account.counters.signedOut"),
        (\.deleted, "account.counters.deleted")
    ]

    init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// Ties the Keychain item to this installation (RN14, L5): the Keychain survives removing the app
    /// and this value does not. Created on first use.
    var installID: UUID {
        if let stored = defaults.string(forKey: Self.installIDEntry).flatMap(UUID.init(uuidString:)) {
            return stored
        }
        return renewInstallID()
    }

    /// Makes any saved item invalid, even if it cannot be deleted now.
    @discardableResult
    func renewInstallID() -> UUID {
        let new = UUID()
        defaults.set(new.uuidString, forKey: Self.installIDEntry)
        return new
    }

    /// Signed in or chose to continue without an account: the entry does not come back (RN2)
    /// until the person signs out or deletes the account (RN10).
    var entryDecided: Bool {
        get { defaults.bool(forKey: Self.entryDecidedEntry) }
        set { defaults.set(newValue, forKey: Self.entryDecidedEntry) }
    }

    /// The last result spoken without a tap, with or without a name (RN6, L10).
    var lastAutomaticSpeechAt: Date? {
        get { defaults.object(forKey: Self.lastAutomaticSpeechEntry) as? Date }
        set { defaults.set(newValue, forKey: Self.lastAutomaticSpeechEntry) }
    }

    /// Local counters for Diagnostics. Never sent anywhere.
    var counters: LoginCounters {
        var counters = LoginCounters()
        for (keyPath, entry) in Self.counterEntries {
            counters[keyPath: keyPath] = defaults.integer(forKey: entry)
        }
        return counters
    }

    func increment(_ counter: WritableKeyPath<LoginCounters, Int>) {
        guard let entry = Self.counterEntries.first(where: { $0.0 == counter })?.1 else { return }
        defaults.set(defaults.integer(forKey: entry) + 1, forKey: entry)
    }
}
