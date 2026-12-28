import Foundation

/// What is kept on this iPhone (RN4): the whole content of the single Keychain item (L4).
public struct StoredAccount: Codable, Equatable, Sendable {
    public var userID: String
    public var name: String?
    /// The installation that saved it. From another installation, it is ignored (RN14, L5).
    public var installID: UUID

    public init(userID: String, name: String?, installID: UUID) {
        self.userID = userID
        self.name = name
        self.installID = installID
    }
}

/// What the screens see. The Apple identifier never gets here.
public struct Account: Equatable, Sendable {
    /// `nil`: Apple did not send it, or the person removed it (RN5, RN17).
    public var name: DisplayName?

    public init(name: DisplayName?) {
        self.name = name
    }
}

public enum LoginFailure: Equatable, Sendable {
    case offline
    case apple
    /// Apple answered, but this iPhone could not keep the account.
    case notSaved
}

public enum AccountState: Equatable, Sendable {
    /// The Keychain was not read yet, or cannot be read now.
    case loading
    case signedOut
    case signingIn
    case failed(LoginFailure)
    case signedIn(Account)

    public var isSignedIn: Bool {
        if case .signedIn = self { true } else { false }
    }
}

/// Local counters for Diagnostics. Never sent anywhere.
public struct LoginCounters: Equatable, Sendable {
    public var seen: Int
    public var signedIn: Int
    public var skipped: Int
    public var canceled: Int
    public var failed: Int
    public var signedOut: Int
    public var deleted: Int

    public init(
        seen: Int = 0,
        signedIn: Int = 0,
        skipped: Int = 0,
        canceled: Int = 0,
        failed: Int = 0,
        signedOut: Int = 0,
        deleted: Int = 0
    ) {
        self.seen = seen
        self.signedIn = signedIn
        self.skipped = skipped
        self.canceled = canceled
        self.failed = failed
        self.signedOut = signedOut
        self.deleted = deleted
    }
}
