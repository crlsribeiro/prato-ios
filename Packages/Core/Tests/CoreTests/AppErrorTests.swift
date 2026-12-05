import Testing
@testable import Core

@Suite("AppError")
struct AppErrorTests {
    @Test(
        "Every error has a localization key in the error namespace",
        arguments: AppError.allCases
    )
    func everyErrorHasLocalizationKey(error: AppError) {
        #expect(error.localizationKey.hasPrefix("error."))
    }

    @Test(
        "Slice 1a errors have their String Catalog keys",
        arguments: [
            (AppError.cameraDenied, "error.cameraDenied"),
            (.cameraUnavailable, "error.cameraUnavailable"),
            (.weightOutOfRange, "error.weightOutOfRange"),
            (.calculationFailed, "error.calculationFailed"),
            (.storageFailed, "error.storageFailed")
        ]
    )
    func sliceOneErrorKeys(error: AppError, key: String) {
        #expect(error.localizationKey == key)
    }

    @Test("Localization keys are unique")
    func localizationKeysAreUnique() {
        let keys = AppError.allCases.map(\.localizationKey)

        #expect(Set(keys).count == keys.count)
    }
}
