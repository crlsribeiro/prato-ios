import Core
import Foundation
import Testing
@testable import Prato

/// Access removed in the Apple Account (login, PR 1l, RN13): the system notice and the card.
@MainActor
@Suite("Account · Access removed")
struct AccountRevocationTests {
    private let rig = AccountTestRig()

    @Test("Acesso revogado na Conta Apple: a sessão termina, com aviso, e as refeições ficam", .tags(.acceptance))
    func revokedAtLaunch() async throws {
        let health = HealthTestRig()
        try health.repository.save(health.lunch(minutesLater: 0))
        rig.authorizer.status = .revoked

        let session = await rig.makeSignedInSession()
        await session.cleanup?.value

        #expect(session.state == .signedOut)
        #expect(AccountEndedBannerModel(hasEnded: session.showsEndedNotice).isVisible)
        #expect(rig.store.item == nil)
        #expect(health.repository.saved.count == 1)
    }

    @Test("Sem internet já com conta: nem o aviso do sistema encerra a sessão sem resposta", .tags(.acceptance))
    func offline() async {
        let session = await rig.makeSignedInSession()
        rig.authorizer.status = .unverifiable

        await rig.postRevocation(to: session)

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(!session.showsEndedNotice)
    }

    @Test("After the system notice, \"revoked\" and \"not found\" end the session", arguments: [
        AppleCredentialStatus.revoked, .notFound
    ])
    func systemNotice(status: AppleCredentialStatus) async {
        let session = await rig.makeSignedInSession()
        rig.authorizer.status = status

        await rig.postRevocation(to: session)

        #expect(session.state == .signedOut)
        #expect(session.showsEndedNotice)
    }

    @Test("After the system notice, an access that is still valid keeps the session")
    func systemNoticeButAuthorized() async {
        let session = await rig.makeSignedInSession()

        await rig.postRevocation(to: session)

        #expect(session.state == .signedIn(as: "Ana"))
    }

    @Test("After deleting the account, removing the access at Apple shows nothing")
    func afterDeleting() async {
        let session = await rig.makeSignedInSession()
        _ = await session.deleteAccount()
        rig.authorizer.status = .revoked

        await rig.postRevocation(to: session)

        #expect(!session.showsEndedNotice)
    }

    @Test("Signing in again closes the card")
    func signInAgain() async {
        rig.authorizer.status = .revoked
        let session = await rig.makeSignedInSession()
        #expect(session.showsEndedNotice)

        await session.signIn()

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(!session.showsEndedNotice)
    }

    @Test("A released session stops listening")
    func release() async {
        var session: AccountSession? = await rig.makeSignedInSession()
        weak var released: AccountSession?
        released = session
        session = nil

        rig.notificationCenter.post(name: Notification.Name("any"), object: nil)

        #expect(released == nil)
    }

    // MARK: The card

    @Test("The card waits for the Apple Health one and for the voice, and shows in one place only")
    func visibility() {
        #expect(AccountEndedBannerModel(hasEnded: true).isVisible)
        #expect(!AccountEndedBannerModel(hasEnded: false).isVisible)
        #expect(!AccountEndedBannerModel(hasEnded: true, healthNoticeShowing: true).isVisible)
        #expect(!AccountEndedBannerModel(hasEnded: true, isSpeaking: true).isVisible)
        #expect(!AccountEndedBannerModel(hasEnded: true, isSettingsOpen: true).isVisible)
        #expect(AccountEndedBannerModel(hasEnded: true, isSettingsOpen: true, hostedBySettings: true).isVisible)
        #expect(!AccountEndedBannerModel(hasEnded: true, hostedBySettings: true).isVisible)
    }

    @Test("Closes by itself after 6 s, except with VoiceOver (closes with OK)")
    func autoDismiss() {
        #expect(AccountEndedBannerModel.autoDismissDelay == .seconds(6))
        #expect(AccountEndedBannerModel.autoDismisses(voiceOver: false))
        #expect(!AccountEndedBannerModel.autoDismisses(voiceOver: true))
    }

    @Test("Texts match the design in Portuguese and English", arguments: [
        ("account.revoked.title", "Sua sessão foi encerrada.", "You were signed out."),
        (
            "account.revoked.body",
            "O acesso do Prato foi removido na sua Conta Apple. Suas refeições continuam aqui.",
            "Prato's access was removed in your Apple Account. Your meals are still here."
        )
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
