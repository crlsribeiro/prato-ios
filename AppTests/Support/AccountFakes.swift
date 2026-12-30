import AuthenticationServices
import Core
import Foundation
@testable import Prato

/// Apple with programmable answers. The hooks run while the sheet (or the question) is open.
@MainActor
final class FakeAppleIDAuthorizer: AppleIDAuthorizing {
    var outcome: AppleSignInOutcome = .authorized(userID: AccountTestRig.userID, givenName: "Ana")
    var status: AppleCredentialStatus = .authorized
    var onSignIn: (() async -> Void)?
    var onStatus: (() async -> Void)?

    private(set) var signInCalls = 0
    private(set) var cancelCalls = 0
    private(set) var checkedUserIDs: [String] = []

    func signIn() async -> AppleSignInOutcome {
        signInCalls += 1
        await onSignIn?()
        return outcome
    }

    func cancel() {
        cancelCalls += 1
    }

    func credentialStatus(forUserID userID: String) async -> AppleCredentialStatus {
        checkedUserIDs.append(userID)
        await onStatus?()
        return status
    }
}

/// The Keychain item in memory. The hooks run in the middle of each operation.
@MainActor
final class FakeAccountStore: AccountStoring {
    struct Failure: Error {}

    var item: StoredAccount?
    var failsToLoad = false
    var failsToSave = false
    var failsToDelete = false
    var onLoad: (() async -> Void)?
    var onSave: (() async -> Void)?
    var onDelete: (() async -> Void)?

    private(set) var saveCalls = 0
    private(set) var deleteCalls = 0

    func load() async throws -> StoredAccount? {
        let found = item
        await onLoad?()
        if failsToLoad { throw Failure() }
        return found
    }

    func save(_ account: StoredAccount) async throws {
        saveCalls += 1
        if failsToSave { throw Failure() }
        item = account
        await onSave?()
    }

    func delete() async throws {
        deleteCalls += 1
        let hook = onDelete
        onDelete = nil
        await hook?()
        if failsToDelete { throw Failure() }
        item = nil
    }
}

struct FakeConnectivity: ConnectivityChecking {
    var online = true

    func isOnline() async -> Bool {
        online
    }
}

/// Session + fake Apple + Keychain in memory + test clock.
@MainActor
final class AccountTestRig {
    static let userID = "001.ana"

    let authorizer = FakeAppleIDAuthorizer()
    let store = FakeAccountStore()
    let defaults = TestDefaults.make()
    let preferences: AccountPreferences
    let notificationCenter = NotificationCenter()
    var online = true
    /// Sunday, 27 Dec 2026, 12:47 in São Paulo.
    let clock = TestClock(Date(timeIntervalSince1970: 1_798_386_420))
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }()

    init() {
        preferences = AccountPreferences(defaults: defaults)
    }

    /// A new session, as in a new launch.
    func makeSession() -> AccountSession {
        let clock = clock
        return AccountSession(
            authorizer: authorizer,
            store: store,
            connectivity: FakeConnectivity(online: online),
            preferences: preferences,
            now: { clock.now },
            calendar: calendar,
            notificationCenter: notificationCenter
        )
    }

    /// The system notice, and the question to Apple that follows it.
    func postRevocation(to session: AccountSession) async {
        notificationCenter.post(name: ASAuthorizationAppleIDProvider.credentialRevokedNotification, object: nil)
        await session.revocationCheck?.value
    }

    /// A session already signed in, after the launch routine.
    func makeSignedInSession(name: String? = "Ana") async -> AccountSession {
        store.item = StoredAccount(userID: Self.userID, name: name, installID: preferences.installID)
        let session = makeSession()
        await session.start()
        return session
    }
}

extension AccountState {
    static func signedIn(as name: String?) -> AccountState {
        .signedIn(Account(name: DisplayName(name)))
    }
}
