import Foundation
import Testing

/// The text of a catalog entry in one language, as the app shows it.
enum CatalogText {
    static func value(_ key: String, language: String) throws -> String {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        return bundle.localizedString(forKey: key, value: nil, table: "Localizable")
    }
}
