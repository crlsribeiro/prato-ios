import Core
import Foundation
import Testing
@testable import Prato

/// RN9: the sentence the app says, built from the String Catalog.
@Suite("Spoken text")
struct SpokenTextTests {
    private func portuguese() throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        return try #require(Bundle(path: path))
    }

    private func summary(_ confidence: Confidence) -> SpokenSummary {
        SpokenSummary(PlateEstimate(
            confidence: confidence,
            totalGrams: 482,
            itemGrams: [:],
            kcal: 640,
            kcalRange: 520 ... 760,
            protein: 38,
            carbs: 72,
            fat: 21,
            marginPercent: confidence == .weighed ? 15 : 30
        ))
    }

    @Test("Com peso, a frase é igual ao design")
    func weighedSentence() throws {
        let text = SpokenText.make(summary(.weighed), bundle: try portuguese())

        #expect(text == "Cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura.")
    }

    @Test("Na análise da foto, a frase diz o número e a faixa; sem faixa, só o número", arguments: [
        (520.0 ... 760.0, "Cerca de 640 calorias, entre 520 e 760. "),
        (640 ... 640, "Cerca de 640 calorias. ")
    ])
    func analysisSentence(range: ClosedRange<Double>, number: String) throws {
        let summary = SpokenSummary(PlateEstimate(
            confidence: .photo, totalGrams: 482, itemGrams: [:], kcal: 640, kcalRange: range,
            protein: 38, carbs: 72, fat: 21, marginPercent: 30
        ))

        let text = SpokenText.analysis(summary, name: "Ana", bundle: try portuguese())

        #expect(text.lowercased().contains(number.lowercased()))
        #expect(text.hasPrefix("Ana, cerca de"))
        #expect(text.hasSuffix("38 gramas de proteína, 72 de carboidrato e 21 de gordura."))
    }

    @Test("Só foto, a frase diz a faixa")
    func photoSentence() throws {
        let text = SpokenText.make(summary(.photo), bundle: try portuguese())

        #expect(text == "Entre 520 e 760 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura.")
    }

    @Test("Com o nome, a frase começa por ele (login, RN6)")
    func namedSentences() throws {
        let bundle = try portuguese()

        #expect(SpokenText.make(summary(.weighed), name: "Ana", bundle: bundle)
            == "Ana, cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura.")
        #expect(SpokenText.make(summary(.photo), name: "Ana", bundle: bundle)
            == "Ana, entre 520 e 760 calorias. Cerca de 38 gramas de proteína, 72 de carboidrato e 21 de gordura.")
    }

    @Test("In English the name also comes first")
    func namedSentencesInEnglish() throws {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(SpokenText.make(summary(.weighed), name: "Ana", bundle: bundle)
            == "Ana, about 640 calories. 38 grams of protein, 72 of carbs and 21 of fat.")
        #expect(SpokenText.make(summary(.photo), name: "Ana", bundle: bundle)
            == "Ana, between 520 and 760 calories. About 38 grams of protein, 72 of carbs and 21 of fat.")
    }

    @Test("The name is text, never part of the format", arguments: ["100%", "%@ %d", "%1$lld"])
    func nameWithPercent(name: String) throws {
        let text = SpokenText.make(summary(.weighed), name: name, bundle: try portuguese())

        #expect(text == "\(name), cerca de 640 calorias. 38 gramas de proteína, 72 de carboidrato e 21 de gordura.")
    }

    @Test("Em inglês a frase também sai do catálogo")
    func englishSentence() throws {
        let path = try #require(Bundle.main.path(forResource: "en", ofType: "lproj"))
        let text = SpokenText.make(summary(.weighed), bundle: try #require(Bundle(path: path)))

        #expect(text == "About 640 calories. 38 grams of protein, 72 of carbs and 21 of fat.")
    }

    @Test("A voz usa o idioma do app", arguments: [
        ("pt-BR", "pt-BR"), ("pt", "pt-BR"), ("en", "en-US"), ("fr", "en-US")
    ])
    func voiceLanguage(localization: String, expected: String) {
        #expect(SpokenText.voiceLanguage(forLocalization: localization) == expected)
    }
}
