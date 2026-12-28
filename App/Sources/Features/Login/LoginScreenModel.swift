import Core
import UIKit

/// What the entry shows for each state of the account. Plain values, tested without UI.
struct LoginScreenModel: Equatable {
    enum Phase: Equatable {
        /// Also while the Keychain was not read yet, and after a cancel (RN7): both buttons ready.
        case ready
        case signingIn
        case failed(LoginFailure)
        /// `nil` name: Apple did not send it (RN5).
        case welcome(name: String?)
    }

    let phase: Phase

    init(state: AccountState) {
        phase = switch state {
        case .loading, .signedOut: .ready
        case .signingIn: .signingIn
        case let .failed(failure): .failed(failure)
        case let .signedIn(account): .welcome(name: account.name?.value)
        }
    }

    var failure: LoginFailure? {
        guard case let .failed(failure) = phase else { return nil }
        return failure
    }

    var isWelcome: Bool {
        guard case .welcome = phase else { return false }
        return true
    }

    /// A second tap does nothing while Apple answers. "Continuar sem conta" always works.
    var acceptsSignIn: Bool {
        switch phase {
        case .ready, .failed: true
        case .signingIn, .welcome: false
        }
    }

    /// Said by VoiceOver when the phase starts. The failure is read by moving the focus to it.
    var announcement: String? {
        switch phase {
        case .ready, .failed: nil
        case .signingIn: String(localized: "login.signingIn")
        case let .welcome(name: .some(name)): String(localized: "login.a11y.welcome \(name)")
        case .welcome(name: .none): String(localized: "login.a11y.signedIn")
        }
    }
}

/// Sizes of the entry that depend on the space or on the text.
enum LoginLayout {
    /// Below this height (iPhone SE) the ring is smaller, so nothing needs scrolling.
    static let compactHeight: CGFloat = 560
    static let nameSize: CGFloat = 48
    static let minimumNameScale: CGFloat = 0.6

    static func ringDiameter(availableHeight: CGFloat) -> CGFloat {
        availableHeight < compactHeight ? 148 : 236
    }

    static func spacing(availableHeight: CGFloat) -> CGFloat {
        availableHeight < compactHeight ? 16 : 24
    }

    /// The Apple title grows with the button. The limit keeps it whole in Portuguese on an iPhone SE.
    static func appleButtonHeight(scaled: CGFloat) -> CGFloat {
        min(max(scaled, 56), 64)
    }

    /// Size of the name inside the ring, down to 60%. `nil`: it does not fit and goes under the ring.
    static func nameSizeInsideRing(_ name: String, diameter: CGFloat) -> CGFloat? {
        let largest = min(nameSize, diameter * nameSize / 236)
        let font = UIFont.systemFont(ofSize: largest, weight: .bold)
        let width = (name as NSString).size(withAttributes: [.font: font]).width
        // The widest line of text that stays away from the ring.
        let available = diameter * 0.74
        let scale = min(1, available / max(width, 1))
        return scale >= minimumNameScale ? largest * scale : nil
    }
}
