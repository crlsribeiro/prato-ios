import Core
import Foundation
import Testing
@testable import Prato

/// The texts of the home, exactly as in the design.
@Suite("Home · Texts")
struct HomeStringsTests {
    @Test("Portuguese and English", arguments: [
        ("home.need", "Para hoje, você precisa de", "For today, you need"),
        ("home.left", "Para hoje, ainda faltam", "For today, you still have"),
        ("home.near", "Você está perto da sua estimativa de hoje.", "You're close to your estimate for today."),
        ("home.above", "Hoje ficou acima da estimativa.", "Today went over the estimate."),
        ("home.above.body", "Um dia não define nada.", "One day doesn't define anything."),
        ("home.ofGoal %@", "de cerca de %@ kcal", "of about %@ kcal"),
        ("home.total", "Total", "Total"),
        ("home.empty.noGoal", "Fotografe sua primeira refeição de hoje.", "Snap your first meal of the day."),
        ("home.water.need %@", "%@ L de água", "%@ L of water"),
        ("home.water.glasses %lld", "cerca de %lld copos", "about %lld glasses"),
        ("home.goalError", "Não consegui abrir sua meta.", "I couldn't open your goal."),
        ("settings.diagnostics.home.opened", "Home aberta", "Home opened"),
        ("settings.diagnostics.home.camera", "Câmera pela home", "Camera from home")
    ])
    func texts(key: String, portuguese: String, english: String) throws {
        #expect(try CatalogText.value(key, language: "pt-BR") == portuguese)
        #expect(try CatalogText.value(key, language: "en") == english)
    }

    @Test("Each time of the day has its greeting and its invite", arguments: ["pt-BR", "en"])
    func times(language: String) throws {
        let keys = DayGreeting.allCases.flatMap { [$0.homeKey, "\($0.homeKey).named %@"] }
            + MealMoment.allCases.map(\.inviteKey)
        let texts = try keys.map { try CatalogText.value($0, language: language) }

        #expect(Set(texts).count == 11)
        #expect(Set(texts).isDisjoint(with: keys))
    }

    @Test("VoiceOver never reads \"~\", only \"cerca de\"", arguments: [
        "home.a11y.ring.goal.approx %lld %lld %lld", "home.a11y.ring.noGoal.approx %lld %lld",
        "home.a11y.ring.past.approx %lld %lld", "home.a11y.left.approx %lld"
    ])
    func approximate(key: String) throws {
        let text = try CatalogText.value(key, language: "pt-BR")

        #expect(text.lowercased().contains("cerca de"))
        #expect(!text.contains("~"))
    }

    @Test("No text of the home blames, praises or asks to compensate (RN25)", arguments: [
        "home.left", "home.near", "home.above", "home.above.body", "home.empty.noGoal"
    ])
    func noBlame(key: String) throws {
        let text = try CatalogText.value(key, language: "pt-BR").lowercased()

        for word in ["parabéns", "falhou", "compense", "demais", "exagerou", "ideal"] {
            #expect(!text.contains(word))
        }
    }
}
