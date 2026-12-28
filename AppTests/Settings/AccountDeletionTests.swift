import Core
import Foundation
import Testing
@testable import Prato

/// "Apagar conta" in Settings (login, PR 1g): confirm, give up, fail and the step left at Apple.
@MainActor
@Suite("Settings · Delete account")
struct AccountDeletionTests {
    private let rig = AccountTestRig()
    private let deletion = AccountDeletion()

    @Test("Apagar só a conta, sem internet: a conta sai e o passo na Apple aparece", .tags(.acceptance))
    func confirm() async {
        rig.online = false
        let session = await rig.makeSignedInSession()

        deletion.ask()
        #expect(deletion.isConfirming)
        await deletion.deleteOnlyAccount(AccountDeletionActions(onlyAccount: session.deleteAccount))

        #expect(session.state == .signedOut)
        #expect(rig.store.item == nil)
        #expect(deletion.showsNextStep)
        #expect(!deletion.didFail)
    }

    @Test("Desistir de apagar: nada muda e a conta continua ativa", .tags(.acceptance))
    func cancel() async {
        let session = await rig.makeSignedInSession()

        deletion.ask()
        deletion.isConfirming = false

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.deleteCalls == 0)
        #expect(!deletion.showsNextStep)
        #expect(!deletion.didFail)
    }

    @Test("When nothing was deleted, it says so and can be tried again")
    func failure() async {
        let session = await rig.makeSignedInSession()
        rig.store.failsToDelete = true

        await deletion.deleteOnlyAccount(AccountDeletionActions(onlyAccount: session.deleteAccount))

        #expect(deletion.didFail)
        #expect(!deletion.showsNextStep)
        #expect(session.state == .signedIn(as: "Ana"))

        deletion.didFail = false
        rig.store.failsToDelete = false
        await deletion.deleteOnlyAccount(AccountDeletionActions(onlyAccount: session.deleteAccount))

        #expect(deletion.showsNextStep)
        #expect(!deletion.didFail)
    }

    @Test("A second confirmation while deleting is ignored")
    func onlyOneAtATime() async {
        var calls = 0

        await deletion.deleteOnlyAccount(AccountDeletionActions(onlyAccount: {
            calls += 1
            await deletion.deleteOnlyAccount(AccountDeletionActions(onlyAccount: {
                calls += 1
                return true
            }))
            return true
        }))

        #expect(calls == 1)
    }

    @Test("The three steps come in order and the web page is Apple's")
    func nextStep() {
        #expect(AccountDeletedSheet.stepKeys == [
            "account.deleted.step1", "account.deleted.step2", "account.deleted.step3"
        ])
        #expect(AccountDeletedSheet.appleAccountURL?.absoluteString == "https://account.apple.com")
    }

    @Test("Texts match the design in Portuguese and English", arguments: [
        ("account.delete", "Apagar conta", "Delete Account"),
        ("account.delete.title", "Apagar sua conta?", "Delete your account?"),
        (
            "account.delete.message",
            "O nome e o identificador saem deste iPhone. Suas refeições não fazem parte da conta e continuam aqui.",
            "Your name and identifier leave this iPhone. Your meals aren't part of the account and stay here."
        ),
        ("account.delete.failed.title", "Não consegui apagar sua conta.", "I couldn't delete your account."),
        ("account.delete.failed.body", "Nada foi apagado. Tente de novo.", "Nothing was deleted. Try again."),
        ("account.deleted.title", "Conta apagada do Prato", "Account deleted from Prato"),
        (
            "account.deleted.body",
            "Falta um passo, que só você pode fazer: parar de usar o Prato na sua Conta Apple.",
            "One step left, and only you can do it: stop using Prato with your Apple Account."
        ),
        (
            "account.deleted.step1",
            "Abra os Ajustes do iPhone e toque no seu nome.",
            "Open iPhone Settings and tap your name."
        ),
        ("account.deleted.step2", "Toque em Iniciar sessão com a Apple.", "Tap Sign in with Apple."),
        ("account.deleted.step3", "Escolha Prato e toque em Apagar.", "Choose Prato and tap Delete."),
        ("account.deleted.mealsStay", "Suas refeições continuam neste iPhone.", "Your meals stay on this iPhone."),
        ("account.deleted.gotIt", "Entendi", "Got It"),
        ("account.deleted.openWeb", "Abrir account.apple.com", "Open account.apple.com")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
