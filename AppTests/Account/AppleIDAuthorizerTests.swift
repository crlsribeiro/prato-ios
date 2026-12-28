import AuthenticationServices
import Core
import Testing
@testable import Prato

/// How Apple's answers become the app's (RN5, RN7, RN8, RN13). The system sheet itself is only tested by hand.
@Suite("Apple ID authorizer")
struct AppleIDAuthorizerTests {
    @Test("Only a cancel is a cancel; any other error is a failure", arguments: [
        (ASAuthorizationError.Code.canceled, AppleSignInOutcome.canceled),
        (.unknown, .failed),
        (.failed, .failed),
        (.invalidResponse, .failed),
        (.notHandled, .failed),
        (.notInteractive, .failed)
    ])
    func outcomeForAppleError(code: ASAuthorizationError.Code, expected: AppleSignInOutcome) {
        #expect(AppleIDAuthorizer.outcome(for: ASAuthorizationError(code)) == expected)
    }

    @Test("An error from another domain is a failure, even with the same number")
    func outcomeForOtherError() {
        let other = NSError(domain: "other", code: ASAuthorizationError.Code.canceled.rawValue)

        #expect(AppleIDAuthorizer.outcome(for: other) == .failed)
    }

    @Test("Each credential state has its status; an unknown one cannot be verified", arguments: [
        (ASAuthorizationAppleIDProvider.CredentialState.authorized, AppleCredentialStatus.authorized),
        (.revoked, .revoked),
        (.notFound, .notFound),
        (.transferred, .unverifiable)
    ])
    func statusWithoutError(state: ASAuthorizationAppleIDProvider.CredentialState, expected: AppleCredentialStatus) {
        #expect(AppleIDAuthorizer.status(for: state, hasError: false) == expected)
    }

    @Test("With an error, revoked is not sure; not found always comes with one")
    func statusWithError() {
        #expect(AppleIDAuthorizer.status(for: .revoked, hasError: true) == .unverifiable)
        #expect(AppleIDAuthorizer.status(for: .notFound, hasError: true) == .notFound)
    }

    @MainActor
    @Test("Cancelling without a request does nothing")
    func cancelWithoutRequest() {
        AppleIDAuthorizer().cancel()
    }
}
