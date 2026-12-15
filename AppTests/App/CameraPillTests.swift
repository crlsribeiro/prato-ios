import Foundation
import Testing

/// Texts of the Today pill on the camera, as the design microcopy.
@Suite("Camera pill strings")
struct CameraPillTests {
    @Test("Pill texts match the design in Portuguese", arguments: [
        ("camera.todayPill %@", "Hoje · %@ kcal"),
        ("camera.todayPill.empty", "Hoje"),
        ("camera.todayPill.approx %@", "Hoje · ~%@ kcal")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }

    @Test("With estimates, VoiceOver says the total is approximate")
    func approximateAccessibilityLabel() throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let key = "camera.a11y.todayPill.approx %lld"
        let format = bundle.localizedString(forKey: key, value: nil, table: "Localizable")

        #expect(
            String(format: format, 1_280)
                == "Hoje, cerca de 1280 calorias, inclui estimativas. Abre a lista do dia."
        )
    }
}
