/// How the Apple sheet ended.
public enum AppleSignInOutcome: Equatable, Sendable {
    /// `givenName` only comes in the first authorization (RN5).
    case authorized(userID: String, givenName: String?)
    case canceled
    case failed
}

/// Sign in with Apple, seen from the rules. The adapter lives in the app target (L1),
/// because Core must build on Linux.
@MainActor
public protocol AppleIDAuthorizing: AnyObject {
    /// Shows the system sheet. Only one request at a time.
    func signIn() async -> AppleSignInOutcome
    /// Gives up on the request in progress, which ends as `.canceled`.
    func cancel()
    /// Never throws: without an answer it is `.unverifiable`.
    func credentialStatus(forUserID userID: String) async -> AppleCredentialStatus
}

/// Where the account is kept: the Keychain in the app.
public protocol AccountStoring: Sendable {
    /// `nil` = no item. Throws when it cannot be read (never treat that as "signed out").
    func load() async throws -> StoredAccount?
    func save(_ account: StoredAccount) async throws
    /// Deleting an item that does not exist succeeds.
    func delete() async throws
}

/// Asked only after a failed sign in, to choose the message (RN8).
public protocol ConnectivityChecking: Sendable {
    func isOnline() async -> Bool
}
