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

    @Test("Texts match the design in Portuguese", arguments: [
        ("settings.about.photo", "Sem peso, o Prato mostra uma faixa a partir da porção típica de cada alimento."),
        ("settings.diagnostics.weighedMeals", "Refeições com peso"),
        ("settings.diagnostics.photoMeals", "Refeições pela foto"),
        ("settings.diagnostics.addWeightUsed", "Adicionar peso usado")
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
