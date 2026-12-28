import Core
import Foundation
import Testing
@testable import Prato

/// "Como chamar você" in Settings (login, PR 1h, RN17).
@MainActor
@Suite("Settings · What to call you")
struct AccountNameEditorTests {
    private let rig = AccountTestRig()
    private let editor = AccountNameEditor()

    @Test("Escolher um nome quando a Apple não entregou: o próximo dia começa por ele", .tags(.acceptance))
    func chooseName() async {
        let session = await rig.makeSignedInSession(name: nil)
        #expect(AccountSectionModel(state: session.state).footerKey == "account.footer.noName")
        _ = session.takeNameForAutomaticSpeech()

        editor.edit(current: nil)
        #expect(editor.draft.isEmpty)
        editor.draft = "Ana"
        await editor.save(session.rename)

        #expect(session.state == .signedIn(as: "Ana"))
        rig.clock.advance(by: 24 * 60 * 60)
        #expect(session.takeNameForAutomaticSpeech() == "Ana")
    }

    @Test("Trocar o nome por um apelido, mesmo sem internet", .tags(.acceptance))
    func nickname() async {
        rig.online = false
        let session = await rig.makeSignedInSession()

        editor.edit(current: "Ana")
        #expect(editor.isEditing)
        #expect(editor.draft == "Ana")
        editor.draft = "  Aninha "
        await editor.save(session.rename)

        #expect(session.state == .signedIn(as: "Aninha"))
        #expect(!editor.didFail)
        #expect(session.takeNameForAutomaticSpeech() == "Aninha")
    }

    @Test("Apagar o nome e continuar com a conta: a fala fica sem nome", .tags(.acceptance))
    func removeName() async {
        let session = await rig.makeSignedInSession()

        editor.edit(current: "Ana")
        editor.draft = ""
        await editor.save(session.rename)

        #expect(session.state == .signedIn(as: nil))
        #expect(rig.store.item != nil)
        #expect(session.takeNameForAutomaticSpeech() == nil)
    }

    @Test("Desistir de trocar o nome: nada muda e a próxima edição começa do nome atual", .tags(.acceptance))
    func cancel() async {
        let session = await rig.makeSignedInSession()

        editor.edit(current: "Ana")
        editor.draft = "Aninha"
        editor.isEditing = false

        #expect(session.state == .signedIn(as: "Ana"))
        #expect(rig.store.saveCalls == 0)
        editor.edit(current: "Ana")
        #expect(editor.draft == "Ana")
    }

    @Test("O nome novo não pôde ser guardado: o anterior continua e dá para tentar de novo", .tags(.acceptance))
    func failure() async {
        let session = await rig.makeSignedInSession()
        rig.store.failsToSave = true

        editor.edit(current: "Ana")
        editor.draft = "Aninha"
        await editor.save(session.rename)

        #expect(editor.didFail)
        #expect(session.state == .signedIn(as: "Ana"))

        rig.store.failsToSave = false
        await editor.save(session.rename)

        #expect(!editor.didFail)
        #expect(session.state == .signedIn(as: "Aninha"))
    }

    @Test("Texts match the design in Portuguese and English", arguments: [
        ("account.name", "Como chamar você", "What to Call You"),
        ("account.name.title", "Como chamo você?", "What should I call you?"),
        (
            "account.name.message",
            "Falo esse nome no primeiro prato do dia. Ele fica só neste iPhone.",
            "I say this name with your first plate of the day. It stays only on this iPhone."
        ),
        ("account.name.placeholder", "Nome ou apelido", "Name or nickname"),
        ("account.name.save", "Salvar", "Save"),
        ("account.name.failed.title", "Não consegui guardar o nome.", "I couldn't save the name."),
        ("account.name.failed.body", "Nada mudou. Tente de novo.", "Nothing changed. Try again.")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
