import Core
import Foundation
import Testing
@testable import Prato

/// The entry: what it shows for each state (login, PR 1j).
@MainActor
@Suite("Login · Entry")
struct LoginScreenModelTests {
    @Test("Each state of the account has its phase", arguments: [
        (AccountState.loading, LoginScreenModel.Phase.ready),
        (.signedOut, .ready),
        (.signingIn, .signingIn),
        (.failed(.offline), .failed(.offline)),
        (.signedIn(Account(name: DisplayName("Ana"))), .welcome(name: "Ana")),
        (.signedIn(Account(name: nil)), .welcome(name: nil))
    ])
    func phases(state: AccountState, phase: LoginScreenModel.Phase) {
        #expect(LoginScreenModel(state: state).phase == phase)
    }

    @Test("The Apple button ignores taps while Apple answers and after signing in", arguments: [
        (AccountState.signedOut, true), (.failed(.apple), true), (.signingIn, false),
        (.signedIn(Account(name: nil)), false)
    ])
    func acceptsSignIn(state: AccountState, accepts: Bool) {
        #expect(LoginScreenModel(state: state).acceptsSignIn == accepts)
    }

    @Test("VoiceOver hears the loading and the welcome; the failure is read by the focus")
    func announcements() {
        #expect(LoginScreenModel(state: .signedOut).announcement == nil)
        #expect(LoginScreenModel(state: .failed(.offline)).announcement == nil)
        #expect(LoginScreenModel(state: .signingIn).announcement == String(localized: "login.signingIn"))
        #expect(LoginScreenModel(state: .signedIn(as: "Ana")).announcement?.contains("Ana") == true)
        #expect(LoginScreenModel(state: .signedIn(as: nil)).announcement == String(localized: "login.a11y.signedIn"))
    }

    // MARK: Sizes

    @Test("The ring is smaller and the texts closer on a short screen", arguments: [
        (500.0, 148.0, 16.0), (559, 148, 16), (560, 236, 24), (700, 236, 24)
    ])
    func shortScreen(height: CGFloat, diameter: CGFloat, spacing: CGFloat) {
        #expect(LoginLayout.ringDiameter(availableHeight: height) == diameter)
        #expect(LoginLayout.spacing(availableHeight: height) == spacing)
    }

    @Test("The Apple button goes from 56 to 64 points", arguments: [(40.0, 56.0), (56, 56), (60, 60), (120, 64)])
    func appleButtonHeight(scaled: CGFloat, height: CGFloat) {
        #expect(LoginLayout.appleButtonHeight(scaled: scaled) == height)
    }

    @Test("A short name is inside the ring at full size; a long one shrinks; a very long one goes under it")
    func nameInsideTheRing() throws {
        let short = try #require(LoginLayout.nameSizeInsideRing("Ana", diameter: 236))
        let long = try #require(LoginLayout.nameSizeInsideRing("Guilherme", diameter: 236))

        #expect(short == 48)
        #expect(long < 48)
        #expect(long >= 48 * 0.6)
        #expect(LoginLayout.nameSizeInsideRing("Maximiliano Wolfeschlegel", diameter: 236) == nil)
    }

    @Test("With VoiceOver the camera waits for the announcement; otherwise 0.45 s + 0.9 s")
    func welcomeTime() {
        #expect(LoginTiming.welcome(voiceOver: false) == .milliseconds(1_350))
        #expect(LoginTiming.welcome(voiceOver: true) == .seconds(5))
    }

    // MARK: Texts

    @Test("Texts match the design in Portuguese and English", arguments: [
        ("login.headline", "Fotografe o prato e eu falo as calorias.", "Snap your plate and I'll say the calories."),
        ("login.benefit", "Com a conta, eu chamo você pelo nome.", "With an account, I call you by name."),
        (
            "login.mealsStay",
            "Entrar não envia suas refeições para lugar nenhum.",
            "Signing in doesn't send your meals anywhere."
        ),
        ("login.continueWithout", "Continuar sem conta", "Continue without an account"),
        ("login.welcome", "Olá,", "Hi,"),
        ("login.a11y.welcome %@", "Olá, %@. Sessão iniciada.", "Hi, %@. You're signed in."),
        ("login.a11y.signedIn", "Sessão iniciada.", "You're signed in.")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
