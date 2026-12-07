import Foundation
import Testing

/// Day list texts in Portuguese are exactly the design microcopy.
@Suite("Today strings")
struct TodayStringsTests {
    @Test("Today texts match the design in Portuguese", arguments: [
        ("today.title", "Hoje"),
        ("today.yesterday", "Ontem"),
        ("today.includesEstimates", "inclui estimativas pela foto"),
        ("today.empty.title", "Nada registrado hoje."),
        ("today.empty.body", "Fotografe seu prato e ouça as calorias em segundos."),
        ("today.empty.pastTitle", "Nada registrado neste dia."),
        ("today.backToToday", "Voltar para hoje"),
        ("today.cta.camera", "Fotografar prato"),
        ("today.saved", "Refeição salva."),
        ("today.undo", "Desfazer"),
        ("today.loadError.title", "Não consegui abrir suas refeições."),
        ("today.loadError.body", "Seus dados continuam no iPhone. Tente de novo."),
        ("today.delete", "Apagar")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
