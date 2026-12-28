/// What Apple says about the person's access to Prato.
public enum AppleCredentialStatus: Equatable, Sendable {
    case authorized
    case revoked
    case notFound
    /// No answer, or one the app does not know (no internet, for example).
    case unverifiable
}

/// Why the app is asking.
public enum CredentialCheckTrigger: Equatable, Sendable {
    /// At launch and on return from the background.
    case appActive
    /// The system said that the access was removed.
    case revocationNotice
}

/// Decides whether the session ends (RN13). In doubt, it stays.
public enum CredentialPolicy {
    public static func endsSession(status: AppleCredentialStatus, trigger: CredentialCheckTrigger) -> Bool {
        switch status {
        case .revoked: true
        // Also the answer of an iPhone without an Apple Account: only the notice makes it sure (L7).
        case .notFound: trigger == .revocationNotice
        case .authorized, .unverifiable: false
        }
    }
}
