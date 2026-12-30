import AuthenticationServices
import Core
import Foundation
import Observation

/// Who is using Prato on this iPhone: an optional identity, without a server. `nil` in the app when the
/// `login` flag is off (L2). It identifies the person but protects nothing.
@MainActor
@Observable
final class AccountSession {
    private(set) var state: AccountState = .loading
    /// The entry shows until the person signs in or continues without an account, and again after
    /// signing out or deleting the account (RN2, RN10).
    /// Known before the Keychain is read, so the first screen never blinks (L6).
    private(set) var needsEntry: Bool
    /// "You were signed out.", until dismissed (RN13).
    private(set) var showsEndedNotice = false

    /// Settings covers the screen below and shows the notice itself.
    var isSettingsOpen = false

    /// Time to go to the entry. While Settings is open, it is still showing what was deleted.
    var isEntryDue: Bool { needsEntry && !isSettingsOpen }

    /// The question to Apple after a revocation notice. Exposed for tests.
    @ObservationIgnored private(set) var revocationCheck: Task<Void, Never>?
    /// The deletion of an item that no longer counts. A new account waits for it. Exposed for tests.
    @ObservationIgnored private(set) var cleanup: Task<Void, Never>?

    @ObservationIgnored private let authorizer: any AppleIDAuthorizing
    @ObservationIgnored private let store: any AccountStoring
    @ObservationIgnored private let connectivity: any ConnectivityChecking
    @ObservationIgnored private let preferences: AccountPreferences
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private let calendar: Calendar

    @ObservationIgnored private var revocationObservation: NotificationObservation?
    /// The Apple identifier of the current session; it never leaves this class.
    @ObservationIgnored private var userID: String?
    /// Authorized by Apple but not saved yet. The name only comes once, so it waits here (L8).
    @ObservationIgnored private var unsavedAccount: StoredAccount?
    /// Each sign in has a number: the answer of an abandoned one is ignored.
    @ObservationIgnored private var attempt = 0

    init(
        authorizer: any AppleIDAuthorizing,
        store: any AccountStoring,
        connectivity: any ConnectivityChecking,
        preferences: AccountPreferences,
        now: @escaping () -> Date = Date.init,
        calendar: Calendar = .autoupdatingCurrent,
        notificationCenter: NotificationCenter = .default
    ) {
        self.authorizer = authorizer
        self.store = store
        self.connectivity = connectivity
        self.preferences = preferences
        self.now = now
        self.calendar = calendar
        needsEntry = !preferences.entryDecided
        observeRevocation(in: notificationCenter)
    }

    // MARK: Launch and return

    func start() async {
        await loadAccount()
        await checkCredential(trigger: .appActive)
    }

    /// Tries again what the launch could not do: read the Keychain or ask Apple.
    func appBecameActive() async {
        await start()
    }

    func dismissEndedNotice() {
        showsEndedNotice = false
    }

    /// The system says, while the app runs, that the access may have been removed. Apple still has to confirm.
    private func observeRevocation(in center: NotificationCenter) {
        let token = center.addObserver(
            forName: ASAuthorizationAppleIDProvider.credentialRevokedNotification,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated {
                self?.revocationCheck = Task { await self?.checkCredential(trigger: .revocationNotice) }
            }
        }
        revocationObservation = NotificationObservation(center: center, token: token)
    }

    // MARK: Signing in

    /// Also "Try Again". An account that Apple already gave is only saved again.
    func signIn() async {
        switch state {
        case .signingIn, .signedIn: return
        case .loading, .signedOut, .failed: break
        }
        attempt += 1
        let current = attempt
        state = .signingIn
        if let unsavedAccount {
            await save(unsavedAccount, attempt: current)
            return
        }
        let outcome = await authorizer.signIn()
        guard attempt == current else { return }
        switch outcome {
        case let .authorized(userID, givenName):
            let name = DisplayName(givenName)?.value
            let account = StoredAccount(userID: userID, name: name, installID: preferences.installID)
            unsavedAccount = account
            await save(account, attempt: current)
        case .canceled:
            preferences.increment(\.canceled)
            state = .signedOut
        case .failed:
            let online = await connectivity.isOnline()
            guard attempt == current else { return }
            fail(online ? .apple : .offline)
        }
    }

    /// Local counters for Diagnostics. Never sent anywhere.
    var counters: LoginCounters {
        preferences.counters
    }

    /// The entry is on screen (Diagnostics).
    func entryShown() {
        preferences.increment(\.seen)
    }

    /// Never waits: a sign in under way is cancelled and its late answer ignored.
    func continueWithoutAccount() {
        attempt += 1
        unsavedAccount = nil
        decideEntry()
        preferences.increment(\.skipped)
        switch state {
        case .signingIn:
            authorizer.cancel()
            state = .signedOut
        case .failed:
            state = .signedOut
        case .loading, .signedOut, .signedIn:
            break
        }
    }

    private func save(_ account: StoredAccount, attempt current: Int) async {
        await cleanup?.value
        // Given up while the old item was being removed: nothing to save.
        guard attempt == current else { return }
        do {
            try await store.save(account)
        } catch {
            guard attempt == current else { return }
            fail(.notSaved)
            return
        }
        guard attempt == current else {
            // Given up while saving: the item must not become a session in the next launch.
            cleanUpStore()
            return
        }
        unsavedAccount = nil
        decideEntry()
        preferences.increment(\.signedIn)
        activate(account)
    }

    private func fail(_ failure: LoginFailure) {
        preferences.increment(\.failed)
        state = .failed(failure)
    }

    private func decideEntry() {
        preferences.entryDecided = true
        needsEntry = false
    }

    /// The person left the account: the entry comes back, now and in the next launches, until they choose.
    private func askEntryAgain() {
        preferences.entryDecided = false
        needsEntry = true
        // Who asked to leave does not need to read that the session ended.
        showsEndedNotice = false
    }

    private func activate(_ account: StoredAccount) {
        userID = account.userID
        showsEndedNotice = false
        state = .signedIn(Account(name: DisplayName(account.name)))
    }

    // MARK: With an account

    /// An empty text removes the name. `false`: nothing changed.
    func rename(to raw: String) async -> Bool {
        guard let userID else { return false }
        let name = DisplayName(raw)?.value
        let account = StoredAccount(userID: userID, name: name, installID: preferences.installID)
        do {
            try await store.save(account)
        } catch {
            return false
        }
        guard self.userID == userID else { return false }
        activate(account)
        return true
    }

    /// `false`: nothing changed.
    func signOut() async -> Bool {
        await removeAccount(counting: \.signedOut)
    }

    /// Removes the name and the identifier from this iPhone. `false`: nothing was deleted.
    func deleteAccount() async -> Bool {
        await removeAccount(counting: \.deleted)
    }

    /// The Keychain goes first: the session only ends when nothing is left there.
    private func removeAccount(counting counter: WritableKeyPath<LoginCounters, Int>) async -> Bool {
        guard userID != nil else { return true }
        do {
            try await store.delete()
        } catch {
            return false
        }
        endSession(counting: counter)
        askEntryAgain()
        return true
    }

    private func endSession(counting counter: WritableKeyPath<LoginCounters, Int>) {
        guard userID != nil else { return }
        userID = nil
        state = .signedOut
        preferences.increment(counter)
    }

    /// Marks today's first automatic speech, with or without an account (L10).
    /// Returns the name only for the first one of the day (RN6).
    func takeNameForAutomaticSpeech() -> String? {
        let moment = now()
        let isFirst = NamedSpeechPolicy.isFirst(
            lastSpokenAt: preferences.lastAutomaticSpeechAt,
            now: moment,
            calendar: calendar
        )
        preferences.lastAutomaticSpeechAt = moment
        guard isFirst, case let .signedIn(account) = state else { return nil }
        return account.name?.value
    }

    // MARK: What was saved before

    /// Runs until the Keychain answers. A sign in that started meanwhile wins over a late answer.
    private func loadAccount() async {
        guard state == .loading else { return }
        let loaded: StoredAccount?
        do {
            loaded = try await store.load()
        } catch {
            // Unreadable is not "signed out": it stays loading and tries again on the next activation.
            return
        }
        guard state == .loading else { return }
        guard let loaded else {
            state = .signedOut
            return
        }
        guard loaded.installID == preferences.installID else {
            // From before a reinstall (RN14), or from a session that ended without deleting it.
            state = .signedOut
            cleanUpStore()
            return
        }
        decideEntry()
        activate(loaded)
    }

    /// RN13: ends the session only with a sure answer, and only if it is still the same person.
    private func checkCredential(trigger: CredentialCheckTrigger) async {
        guard let checked = userID else { return }
        let status = await authorizer.credentialStatus(forUserID: checked)
        guard userID == checked, CredentialPolicy.endsSession(status: status, trigger: trigger) else { return }
        userID = nil
        state = .signedOut
        showsEndedNotice = true
        // Even if the deletion fails, the item no longer belongs to this installation.
        preferences.renewInstallID()
        cleanUpStore()
    }

    private func cleanUpStore() {
        let store = store
        let previous = cleanup
        cleanup = Task {
            await previous?.value
            try? await store.delete()
        }
    }
}

// MARK: Deleting with the meals

extension AccountSession {
    /// The account goes first because it can be put back; the meals cannot. `deleteMeals` is all or nothing.
    /// The session only changes at the end, so a failure leaves the person where they were.
    func deleteAccount(andMeals deleteMeals: () throws -> Void) async -> AccountDeletionOutcome {
        let copy = currentAccount
        if copy != nil {
            do {
                try await store.delete()
            } catch {
                return .nothingDeleted
            }
            // If the app closes before the end, the next launch already opens on the entry.
            preferences.entryDecided = false
        }
        do {
            try deleteMeals()
        } catch {
            if let copy, await putBack(copy) { return .nothingDeleted }
            endSession(counting: \.deleted)
            if copy != nil { askEntryAgain() }
            return .onlyAccount
        }
        endSession(counting: \.deleted)
        if copy != nil { askEntryAgain() }
        // If the access was removed meanwhile, its card would say that the meals are still here.
        showsEndedNotice = false
        return .accountAndMeals
    }

    private var currentAccount: StoredAccount? {
        guard let userID, case let .signedIn(account) = state else { return nil }
        return StoredAccount(userID: userID, name: account.name?.value, installID: preferences.installID)
    }

    /// `false`: the session ended meanwhile, or the Keychain did not take the account back.
    private func putBack(_ account: StoredAccount) async -> Bool {
        guard userID == account.userID else { return false }
        do {
            try await store.save(account)
        } catch {
            return false
        }
        guard userID == account.userID else { return false }
        preferences.entryDecided = true
        return true
    }
}
