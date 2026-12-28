import Core
import Foundation
import Testing
@testable import Prato

/// One row of the design table: what the section shows for a state.
struct ExpectedAccountSection: Sendable, CustomTestStringConvertible {
    let state: AccountState
    let content: AccountSectionModel.Content
    let footerKey: String

    var testDescription: String { "\(state)" }
}

/// Ajustes > Conta (login, PR 1f): signing in and out.
@MainActor
@Suite("Settings · Account")
struct AccountSectionTests {
    @Test("Each state has its content and footer", arguments: [
        ExpectedAccountSection(
            state: .loading,
            content: .signIn(isWorking: false, failure: nil), footerKey: "account.footer.signedOut"
        ),
        ExpectedAccountSection(
            state: .signedOut,
            content: .signIn(isWorking: false, failure: nil), footerKey: "account.footer.signedOut"
        ),
        ExpectedAccountSection(
            state: .signingIn,
            content: .signIn(isWorking: true, failure: nil), footerKey: "account.footer.signedOut"
        ),
        ExpectedAccountSection(
            state: .failed(.offline),
            content: .signIn(isWorking: false, failure: .offline), footerKey: "account.footer.signedOut"
        ),
        ExpectedAccountSection(
            state: .signedIn(Account(name: DisplayName("Ana"))),
            content: .signedIn(name: "Ana"), footerKey: "account.footer.signedIn"
        ),
        ExpectedAccountSection(
            state: .signedIn(Account(name: nil)),
            content: .signedIn(name: nil), footerKey: "account.footer.noName"
        )
    ])
    func contentByState(expected: ExpectedAccountSection) {
        let model = AccountSectionModel(state: expected.state)

        #expect(model.content == expected.content)
        #expect(model.footerKey == expected.footerKey)
    }

    @Test("Each failure has its icon and text", arguments: [
        (LoginFailure.offline, "wifi.exclamationmark", "login.error.offline"),
        (.apple, "exclamationmark.triangle", "login.error.failed"),
        (.notSaved, "exclamationmark.triangle", "login.error.notSaved")
    ])
    func failureTexts(failure: LoginFailure, icon: String, key: String) {
        #expect(failure.iconName == icon)
        #expect(failure.messageKey == key)
    }

    @Test("Status rows only while signing in or after a failure", arguments: [
        (AccountState.loading, false), (.signedOut, false), (.signingIn, true), (.failed(.apple), true),
        (.signedIn(Account(name: nil)), false)
    ])
    func statusRows(state: AccountState, visible: Bool) {
        #expect(AccountSectionModel(state: state).hasStatusRows == visible)
    }

    @Test("The ring shows the first letter in upper case, or a person without a name", arguments: [
        ("Ana", "A"), ("érica", "É"), (nil, nil)
    ])
    func initial(name: String?, expected: String?) {
        #expect(AccountSectionModel(state: .signedIn(Account(name: DisplayName(name)))).initial == expected)
    }

    @Test("Texts match the design in Portuguese and English", arguments: [
        ("account.title", "Conta", "Account"),
        (
            "account.footer.signedOut",
            "Com a conta, eu chamo você pelo nome. Entrar não envia suas refeições para lugar nenhum.",
            "With an account, I call you by name. Signing in doesn't send your meals anywhere."
        ),
        (
            "account.footer.signedIn",
            "As refeições são deste iPhone, não da conta. Quem entrar aqui vê as mesmas.",
            "Meals belong to this iPhone, not to the account. Anyone who signs in here sees the same ones."
        ),
        (
            "account.footer.noName",
            "Ainda não tenho um nome para chamar você. Escolha um em “Como chamar você”. "
                + "As refeições são deste iPhone, não da conta.",
            "I don't have a name for you yet. Choose one in “What to Call You”. "
                + "Meals belong to this iPhone, not to the account."
        ),
        ("account.noName", "Conta Apple", "Apple Account"),
        ("account.method", "Usando Iniciar sessão com a Apple", "Using Sign in with Apple"),
        ("account.signOut", "Sair", "Sign Out"),
        ("account.signOut.title", "Sair da conta?", "Sign out?"),
        ("account.signOut.message", "Suas refeições continuam neste iPhone.", "Your meals stay on this iPhone."),
        ("account.signOut.failed.title", "Não consegui sair da conta.", "I couldn't sign you out."),
        ("account.signOut.failed.body", "Nada mudou. Tente de novo.", "Nothing changed. Try again."),
        ("login.signingIn", "Iniciando sessão…", "Signing in…"),
        (
            "login.error.offline",
            "Sem internet para iniciar a sessão. Confira a conexão.",
            "No internet to sign in. Check your connection."
        ),
        (
            "login.error.failed",
            "Não consegui iniciar sua sessão. Confira sua Conta Apple nos Ajustes do iPhone e tente de novo.",
            "I couldn't sign you in. Check your Apple Account in iPhone Settings and try again."
        ),
        (
            "login.error.notSaved",
            "Não consegui guardar sua conta neste iPhone. Tente de novo.",
            "I couldn't save your account on this iPhone. Try again."
        )
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        for (language, expected) in [("pt-BR", portuguese), ("en", english)] {
            let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
            let bundle = try #require(Bundle(path: path))
            #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
        }
    }

    @Test("The Apple button fills the row up to the maximum width", arguments: [
        (CGFloat?.none, CGFloat(375)), (320, 320), (700, 375)
    ])
    func buttonWidth(proposed: CGFloat?, expected: CGFloat) {
        #expect(AppleSignInButton.width(proposed: proposed) == expected)
    }
}
