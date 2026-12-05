import DesignSystem
import Foundation
import Testing

/// Design system components read their texts from the app String Catalog.
/// Every key they use must exist in English and Portuguese.
@Suite("Design system strings")
struct DesignSystemStringsTests {
    @Test(
        "Each design system key is translated",
        arguments: DesignSystemStrings.allKeys, ["en", "pt-BR"]
    )
    func keyIsTranslated(key: String, language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let missing = "__missing__"

        let text = bundle.localizedString(forKey: key, value: missing, table: "Localizable")

        #expect(text != missing)
        #expect(text != key)
    }

    @Test("Confidence titles match the design in Portuguese", arguments: [
        ("confidence.photo", "Estimativa pela foto"),
        ("confidence.weighed", "Com peso real"),
        ("confidence.photo.short", "Pela foto"),
        ("confidence.weighed.short", "Peso real")
    ])
    func confidenceTitles(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
