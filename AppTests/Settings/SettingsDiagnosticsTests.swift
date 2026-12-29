import Core
import Foundation
import Testing
@testable import Prato

/// Settings changes of slice 3a (so-foto-sem-peso): "Sobre os valores" and the meal counters.
@MainActor
@Suite("Settings · Photo estimate and diagnostics")
struct SettingsDiagnosticsTests {
    @Test("Diagnostics in Dev and QA when Apple Health or Skip weight is on, never in Prod", arguments: [
        (AppEnvironment.dev, true, false, true),
        (.dev, false, true, true),
        (.qa, false, true, true),
        (.qa, true, true, true),
        (.prod, false, true, false),
        (.prod, true, true, false),
        (.dev, false, false, false)
    ])
    func visibility(environment: AppEnvironment, healthOn: Bool, skipWeightOn: Bool, visible: Bool) {
        let isVisible = DiagnosticsSection.isVisible(
            environment: environment,
            healthEnabled: healthOn,
            skipWeightEnabled: skipWeightOn
        )

        #expect(isVisible == visible)
    }

    @Test("The login alone also shows Diagnostics, never in Prod", arguments: [
        (AppEnvironment.dev, true), (.qa, true), (.prod, false)
    ])
    func loginVisibility(environment: AppEnvironment, visible: Bool) {
        let isVisible = DiagnosticsSection.isVisible(
            environment: environment, healthEnabled: false, loginEnabled: true
        )

        #expect(isVisible == visible)
    }

    @Test("The daily goal alone also shows Diagnostics, never in Prod", arguments: [
        (AppEnvironment.dev, true), (.qa, true), (.prod, false)
    ])
    func goalVisibility(environment: AppEnvironment, visible: Bool) {
        let isVisible = DiagnosticsSection.isVisible(
            environment: environment, healthEnabled: false, goalEnabled: true
        )

        #expect(isVisible == visible)
    }

    @Test("Only three counters of the questionnaire: seen, completed and skipped")
    func goalRows() {
        #expect(DiagnosticsSection.goalRows.map(\.titleKey) == [
            "seen", "completed", "skipped"
        ].map { "settings.diagnostics.goal.\($0)" })
        #expect(DiagnosticsSection.goalRows.map(\.event) == [.seen, .completed, .skipped])
        #expect(SettingsInfo(catalogVersion: "TACO").goalCounters == nil)
    }

    @Test("The home alone also shows Diagnostics, never in Prod", arguments: [
        (AppEnvironment.dev, true), (.qa, true), (.prod, false)
    ])
    func homeVisibility(environment: AppEnvironment, visible: Bool) {
        let isVisible = DiagnosticsSection.isVisible(
            environment: environment, healthEnabled: false, homeEnabled: true
        )

        #expect(isVisible == visible)
        #expect(DiagnosticsSection.homeRows.map(\.event) == [.opened, .camera])
        #expect(DiagnosticsSection.homeRows.map(\.titleKey) == [
            "settings.diagnostics.home.opened", "settings.diagnostics.home.camera"
        ])
    }

    @Test("The seven login counters, each one in its row")
    func loginRows() {
        let counters = LoginCounters(
            seen: 1, signedIn: 2, skipped: 3, canceled: 4, failed: 5, signedOut: 6, deleted: 7
        )

        #expect(DiagnosticsSection.loginRows.map { counters[keyPath: $0.counter] } == [1, 2, 3, 4, 5, 6, 7])
        #expect(DiagnosticsSection.loginRows.map(\.titleKey) == [
            "seen", "signedIn", "skipped", "canceled", "failed", "signedOut", "deleted"
        ].map { "settings.diagnostics.login.\($0)" })
    }

    @Test("What the person does reaches the counters of Diagnostics")
    func loginCountersFromTheSession() async {
        let rig = AccountTestRig()
        let session = rig.makeSession()

        session.entryShown()
        rig.authorizer.outcome = .canceled
        await session.signIn()
        rig.authorizer.outcome = .failed
        await session.signIn()
        session.continueWithoutAccount()
        rig.authorizer.outcome = .authorized(userID: AccountTestRig.userID, givenName: "Ana")
        await session.signIn()
        _ = await session.signOut()
        await session.signIn()
        _ = await session.deleteAccount()

        #expect(session.counters == LoginCounters(
            seen: 1, signedIn: 2, skipped: 1, canceled: 1, failed: 1, signedOut: 1, deleted: 1
        ))
    }

    @Test("Texts match the design in Portuguese", arguments: [
        ("settings.about.photo", "Sem peso, o Prato mostra uma faixa a partir da porção típica de cada alimento."),
        ("settings.diagnostics.weighedMeals", "Refeições com peso"),
        ("settings.diagnostics.photoMeals", "Refeições pela foto"),
        ("settings.diagnostics.addWeightUsed", "Adicionar peso usado"),
        ("settings.diagnostics.goal.seen", "Questionário visto"),
        ("settings.diagnostics.goal.completed", "Questionário concluído"),
        ("settings.diagnostics.goal.skipped", "Questionário pulado"),
        ("settings.diagnostics.login.seen", "Entrada vista"),
        ("settings.diagnostics.login.signedIn", "Entrou"),
        ("settings.diagnostics.login.skipped", "Continuou sem conta"),
        ("settings.diagnostics.login.canceled", "Cancelou"),
        ("settings.diagnostics.login.failed", "Erro ao entrar"),
        ("settings.diagnostics.login.signedOut", "Saiu"),
        ("settings.diagnostics.login.deleted", "Apagou a conta")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }

    @Test("Settings without the flag shows no meal counters")
    func defaultsAreOff() {
        let info = SettingsInfo(catalogVersion: "TACO")

        #expect(info.skipWeightEnabled == false)
        #expect(info.mealCounts() == nil)
        #expect(info.addWeightUsed() == 0)
    }
}
