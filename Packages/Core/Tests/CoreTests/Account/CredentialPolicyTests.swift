import Testing
@testable import Core

@Suite("CredentialPolicy")
struct CredentialPolicyTests {
    @Test("Only a sure answer ends the session (RN13, L7)", arguments: [
        (AppleCredentialStatus.authorized, CredentialCheckTrigger.appActive, false),
        (.revoked, .appActive, true),
        (.notFound, .appActive, false),
        (.unverifiable, .appActive, false),
        (.authorized, .revocationNotice, false),
        (.revoked, .revocationNotice, true),
        (.notFound, .revocationNotice, true),
        (.unverifiable, .revocationNotice, false)
    ])
    func endsSession(status: AppleCredentialStatus, trigger: CredentialCheckTrigger, ends: Bool) {
        #expect(CredentialPolicy.endsSession(status: status, trigger: trigger) == ends)
    }
}
