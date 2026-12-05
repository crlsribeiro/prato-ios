import Core
import Foundation
import Testing

/// Every error a slice 1a screen can show has text in English and Portuguese.
@Suite("Error strings")
struct ErrorStringsTests {
    static let sliceOneErrors: [AppError] = [
        .cameraDenied,
        .cameraUnavailable,
        .weightOutOfRange,
        .calculationFailed,
        .storageFailed
    ]

    @Test(
        "Each slice 1a error is translated",
        arguments: sliceOneErrors, ["en", "pt-BR"]
    )
    func errorIsTranslated(error: AppError, language: String) throws {
        let path = try #require(Bundle.main.path(forResource: language, ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let missing = "__missing__"

        let text = bundle.localizedString(forKey: error.localizationKey, value: missing, table: "Localizable")

        #expect(text != missing)
        #expect(text != error.localizationKey)
    }
}
