import Foundation
import Testing
@testable import Prato

/// "Sobre" (slice 6).
@Suite("Settings · About")
struct AboutTests {
    @Test("Versão real: a do build, sem mudar nenhum texto", .tags(.acceptance), arguments: [
        ("0.1.0", "1"), ("1.0.0", "7")
    ])
    func version(number: String, build: String) {
        let version = AppVersion(info: ["CFBundleShortVersionString": number, "CFBundleVersion": build])

        #expect(version.number == number)
        #expect(version.build == build)
    }

    @Test("Este build é o 1.0.0", .tags(.acceptance))
    func thisBuild() {
        #expect(AppVersion().number == "1.0.0")
        #expect(!AppVersion().build.isEmpty)
    }

    @Test("Política ou contato não definidos: nenhum link vazio", .tags(.acceptance), arguments: [
        [:], ["PrivacyPolicyPage": "", "SupportEmail": ""], ["PrivacyPolicyPage": "  ", "SupportEmail": "  "],
        ["PrivacyPolicyPage": "no address", "SupportEmail": "nobody"],
        ["PrivacyPolicyPage": "host", "SupportEmail": "a@b"]
    ])
    func missingLinks(info: [String: String]) {
        let links = AboutLinks(info: info)

        #expect(links.privacyPolicy == nil)
        #expect(links.contact == nil)
    }

    @Test("Com os valores definidos, os dois links abrem o lugar certo")
    func links() {
        let links = AboutLinks(info: ["PrivacyPolicyPage": "example.com/privacy", "SupportEmail": "help@example.com"])

        #expect(links.privacyPolicy?.absoluteString == "https://example.com/privacy")
        #expect(links.contact?.absoluteString == "mailto:help@example.com")
    }

    @Test("O build declara os dois campos, para haver um lugar só para preencher", arguments: [
        "PrivacyPolicyPage", "SupportEmail"
    ])
    func declared(entry: String) {
        #expect(Bundle.main.infoDictionary?[entry] is String)
    }

    @Test("Fontes: a citação completa da TACO e, com a análise da foto, a da USDA", .tags(.acceptance))
    func sources() {
        #expect(FoodSourceCitation.used(sendsPhotos: false) == [.taco])
        #expect(FoodSourceCitation.used(sendsPhotos: true) == [.usda, .taco])
        for part in ["NEPA", "UNICAMP", "Tabela Brasileira de Composição de Alimentos", "4. ed.", "Campinas", "2011"] {
            #expect(FoodSourceCitation.taco.citation.contains(part), "\(part)")
        }
        for part in ["Department of Agriculture", "FoodData Central", "FNDDS", "2021-2023"] {
            #expect(FoodSourceCitation.usda.citation.contains(part), "\(part)")
        }
        #expect(FoodSourceCitation.allCases.allSatisfy { $0.page != nil })
    }

    @Test("Textos nos dois idiomas", arguments: [
        ("about.title", "Sobre", "About"),
        ("about.version %@", "Versão %@", "Version %@"),
        ("about.source.usda.terms", "Domínio público (CC0 1.0).", "Public domain (CC0 1.0)."),
        (
            "about.source.taco.terms",
            "É permitida a reprodução parcial ou total desta obra, desde que citada a fonte.",
            "Partial or total reproduction of this work is allowed, as long as the source is cited."
        )
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }
}
