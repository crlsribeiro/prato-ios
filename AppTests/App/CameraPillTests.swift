import Foundation
import Testing

/// Texts of the Today pill on the camera, as the design microcopy.
@Suite("Camera pill strings")
struct CameraPillTests {
    @Test("Pill texts match the design in Portuguese", arguments: [
        ("camera.todayPill %@", "Hoje · %@ kcal"),
        ("camera.todayPill.empty", "Hoje")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
