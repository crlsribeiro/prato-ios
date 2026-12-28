import AuthenticationServices
import Core
import UIKit

/// Sign in with Apple through the system sheet. Asks only for the name (RN4). The tokens are ignored:
/// there is no server to check them, so the login identifies the person but protects nothing.
@MainActor
final class AppleIDAuthorizer: NSObject, AppleIDAuthorizing {
    private struct Request {
        let controller: ASAuthorizationController
        /// The controller keeps only a weak reference to it.
        let presenter: SheetPresenter
        let continuation: CheckedContinuation<AppleSignInOutcome, Never>
    }

    private var request: Request?

    func signIn() async -> AppleSignInOutcome {
        guard request == nil else { return .canceled }
        guard let window = Self.activeWindow() else { return .failed }
        let appleRequest = ASAuthorizationAppleIDProvider().createRequest()
        appleRequest.requestedScopes = [.fullName]
        let controller = ASAuthorizationController(authorizationRequests: [appleRequest])
        let presenter = SheetPresenter(window: window)
        controller.delegate = self
        controller.presentationContextProvider = presenter
        return await withCheckedContinuation { continuation in
            request = Request(controller: controller, presenter: presenter, continuation: continuation)
            controller.performRequests()
        }
    }

    /// Answers right away; the late answer of the system is ignored by `finish`.
    func cancel() {
        guard let request else { return }
        finish(ObjectIdentifier(request.controller), with: .canceled)
        request.controller.cancel()
    }

    func credentialStatus(forUserID userID: String) async -> AppleCredentialStatus {
        await withCheckedContinuation { continuation in
            // `@Sendable`: the answer comes on another queue and must not inherit the main actor.
            ASAuthorizationAppleIDProvider().getCredentialState(forUserID: userID) { @Sendable state, error in
                continuation.resume(returning: Self.status(for: state, hasError: error != nil))
            }
        }
    }

    private func finish(_ controllerID: ObjectIdentifier, with outcome: AppleSignInOutcome) {
        guard let request, ObjectIdentifier(request.controller) == controllerID else { return }
        self.request = nil
        request.continuation.resume(returning: outcome)
    }

    private static func activeWindow() -> UIWindow? {
        let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
        return scenes.first { $0.activationState == .foregroundActive }?.keyWindow ?? scenes.first?.keyWindow
    }

    // MARK: Apple's answers (tested without the sheet)

    nonisolated static func outcome(for error: any Error) -> AppleSignInOutcome {
        (error as? ASAuthorizationError)?.code == .canceled ? .canceled : .failed
    }

    /// "Not found" always comes with an error. "Revoked" with an error is not an answer to trust,
    /// because it would end the session (RN13).
    nonisolated static func status(
        for state: ASAuthorizationAppleIDProvider.CredentialState,
        hasError: Bool
    ) -> AppleCredentialStatus {
        switch state {
        case .authorized: .authorized
        case .revoked: hasError ? .unverifiable : .revoked
        case .notFound: .notFound
        default: .unverifiable
        }
    }
}

extension AppleIDAuthorizer: ASAuthorizationControllerDelegate {
    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithAuthorization authorization: ASAuthorization
    ) {
        let credential = authorization.credential as? ASAuthorizationAppleIDCredential
        let outcome = credential.map {
            AppleSignInOutcome.authorized(userID: $0.user, givenName: $0.fullName?.givenName)
        }
        let controllerID = ObjectIdentifier(controller)
        Task { @MainActor [weak self] in self?.finish(controllerID, with: outcome ?? .failed) }
    }

    nonisolated func authorizationController(
        controller: ASAuthorizationController,
        didCompleteWithError error: any Error
    ) {
        let outcome = Self.outcome(for: error)
        let controllerID = ObjectIdentifier(controller)
        Task { @MainActor [weak self] in self?.finish(controllerID, with: outcome) }
    }
}

/// The window that shows the sheet, found before asking.
@MainActor
private final class SheetPresenter: NSObject, ASAuthorizationControllerPresentationContextProviding {
    private let window: UIWindow

    init(window: UIWindow) {
        self.window = window
    }

    func presentationAnchor(for controller: ASAuthorizationController) -> ASPresentationAnchor {
        window
    }
}
