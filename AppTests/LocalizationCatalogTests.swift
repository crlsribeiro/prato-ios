import Core
import Foundation
import Testing

/// Every entry of the String Catalogs has English and Portuguese text, with the same placeholders.
/// Reads the source `.xcstrings`, so a key added in English only fails here before reaching a screen.
@Suite("String Catalog completeness")
struct LocalizationCatalogTests {
    private static let resources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent()
        .deletingLastPathComponent()
        .appendingPathComponent("App/Resources")

    private struct Entry {
        let key: String
        let values: [String: String]
        /// Plural forms ("one", "other"...) by language; empty for plain entries.
        let pluralForms: [String: Set<String>]
    }

    private static func entries(of catalog: String) throws -> [Entry] {
        let data = try Data(contentsOf: resources.appendingPathComponent(catalog))
        let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: [String: Any]])
        return strings.map { key, entry in
            let localizations = entry["localizations"] as? [String: [String: Any]] ?? [:]
            // Plural entries are checked by their "other" form (the one with the number).
            let values = localizations.compactMapValues { localization -> String? in
                translated(localization) ?? translated(plurals(of: localization)["other"])
            }
            let pluralForms = localizations.mapValues(translatedPluralForms).filter { !$0.value.isEmpty }
            return Entry(key: key, values: values, pluralForms: pluralForms)
        }
    }

    private static func translated(_ localization: Any?) -> String? {
        guard let unit = (localization as? [String: Any])?["stringUnit"] as? [String: Any],
              unit["state"] as? String == "translated"
        else { return nil }
        return unit["value"] as? String
    }

    private static func translatedPluralForms(of localization: [String: Any]) -> Set<String> {
        let forms = plurals(of: localization)
        return Set(forms.keys.filter { translated(forms[$0]) != nil })
    }

    private static func plurals(of localization: [String: Any]) -> [String: Any] {
        let variations = localization["variations"] as? [String: Any]
        return variations?["plural"] as? [String: Any] ?? [:]
    }

    /// "%1$lld", "%@", "%lld"... without positions, so "%1$lld e %2$lld" matches "%lld and %lld".
    private static func placeholders(in text: String) -> [String] {
        let pattern = /%(?:\d+\$)?(lld|ld|d|@|f|\.\d+f)/
        return text.matches(of: pattern).map { String($0.output.1) }.sorted()
    }

    @Test(
        "Every catalog entry is translated to en and pt-BR",
        arguments: ["Localizable.xcstrings", "InfoPlist.xcstrings"]
    )
    func everyEntryIsTranslated(catalog: String) throws {
        let entries = try Self.entries(of: catalog)
        #expect(!entries.isEmpty)
        for entry in entries {
            for language in ["en", "pt-BR"] {
                let value = entry.values[language] ?? ""
                #expect(!value.isEmpty, "\(entry.key) has no \(language) text")
            }
        }
    }

    @Test("English and Portuguese use the same placeholders", arguments: ["Localizable.xcstrings"])
    func samePlaceholders(catalog: String) throws {
        for entry in try Self.entries(of: catalog) {
            let english = Self.placeholders(in: entry.values["en"] ?? "")
            let portuguese = Self.placeholders(in: entry.values["pt-BR"] ?? "")
            #expect(english == portuguese, "\(entry.key) placeholders differ")
        }
    }

    @Test("Plural entries have the one and other forms in en and pt-BR")
    func pluralForms() throws {
        for entry in try Self.entries(of: "Localizable.xcstrings") where !entry.pluralForms.isEmpty {
            for language in ["en", "pt-BR"] {
                let forms = entry.pluralForms[language] ?? []
                #expect(forms.isSuperset(of: ["one", "other"]), "\(entry.key) misses a \(language) plural form")
            }
        }
    }

    @Test("Every food of the bundled catalog has a translated name")
    func foodNames() throws {
        let keys = Set(try Self.entries(of: "Localizable.xcstrings").map(\.key))
        let catalog = try BundledFoodCatalog.load()

        for food in catalog.foods {
            #expect(keys.contains(food.nameKey), "\(food.nameKey) is missing")
        }
    }

    @Test("Food names in Portuguese match the design grid", arguments: [
        ("food.rice", "Arroz"),
        ("food.beansCarioca", "Feijão"),
        ("food.chickenGrilled", "Frango grelhado"),
        ("food.beefGrilled", "Carne bovina"),
        ("food.greenSalad", "Salada verde")
    ])
    func foodNameText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
