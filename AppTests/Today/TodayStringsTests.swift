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
        ("today.delete", "Apagar"),
        ("today.savedLocalOnly", "Refeição salva no Prato."),
        ("today.health.asking", "Pedindo acesso ao Apple Saúde…"),
        ("today.health.saved", "No Apple Saúde"),
        ("today.healthOff", "O Apple Saúde está desligado para o Prato."),
        ("today.settingsLink", "Ajustes"),
        ("today.healthWriteFailed", "Não consegui gravar no Apple Saúde agora; tento de novo depois."),
        ("today.a11y.healthSaved", "Refeição gravada no Apple Saúde."),
        ("today.delete.healthMessage", "Ela também sai do Apple Saúde."),
        ("today.deleted.healthKept.title", "Apagada no Prato."),
        ("today.deleted.healthKept.body", "No Apple Saúde ela continua; apague por lá.")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }

    @Test("A photo meal row reads the estimate before the range (RN10)")
    func photoRowAccessibilityLabel() throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let key = "today.meal.a11y.photo %@ %lld %lld"
        let format = bundle.localizedString(forKey: key, value: nil, table: "Localizable")

        #expect(
            String(format: format, "20:15", 450, 830)
                == "20:15, estimativa pela foto, entre 450 e 830 calorias."
        )
    }

    @Test("The VoiceOver undo announcement says how long the window lasts")
    func undoAnnouncement() throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let format = bundle.localizedString(forKey: "today.a11y.undoAvailable %lld", value: nil, table: "Localizable")

        #expect(String(format: format, 5) == "Refeição salva. Desfazer disponível por 5 segundos.")
        #expect(String(format: format, 10) == "Refeição salva. Desfazer disponível por 10 segundos.")
    }
}
