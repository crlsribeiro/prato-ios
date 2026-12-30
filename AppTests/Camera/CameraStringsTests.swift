import Foundation
import Testing

/// Camera texts in Portuguese are exactly the design microcopy.
@Suite("Camera strings")
struct CameraStringsTests {
    @Test("Camera texts match the design in Portuguese", arguments: [
        ("camera.hint", "Enquadre o prato"),
        ("camera.hint.photo", "Enquadre a comida ou a bebida"),
        ("camera.error.title", "A câmera não abriu."),
        ("camera.error.body", "Feche outros apps que usam a câmera ou escolha uma foto da galeria."),
        ("camera.denied.title", "O Prato precisa da câmera para ver seu prato."),
        ("camera.denied.body", "A foto fica só no seu iPhone."),
        ("action.openSettings", "Abrir Ajustes"),
        ("action.pickFromLibrary", "Escolher da galeria"),
        ("action.tryAgain", "Tentar de novo"),
        ("camera.a11y.shutter", "Tirar foto do prato")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
