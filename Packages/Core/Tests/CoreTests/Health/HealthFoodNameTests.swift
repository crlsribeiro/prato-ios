import Testing
@testable import Core

@Suite("HealthFoodName")
struct HealthFoodNameTests {
    @Test("Joins the food names with a comma, capital letter only on the first (RN8)")
    func joinsWithCommaAndCapitalizesFirstOnly() {
        let name = HealthFoodName.make(from: ["Arroz", "Feijão carioca", "Frango grelhado"])

        #expect(name == "Arroz, feijão carioca, frango grelhado")
    }

    @Test("Capitalizes the first name even when it arrives in lower case")
    func capitalizesFirstName() {
        #expect(HealthFoodName.make(from: ["ovo cozido", "Salada verde"]) == "Ovo cozido, salada verde")
    }

    @Test("A single food keeps its name")
    func singleFood() {
        #expect(HealthFoodName.make(from: ["Mandioca cozida"]) == "Mandioca cozida")
    }

    @Test("An empty list gives an empty name")
    func emptyList() {
        #expect(HealthFoodName.make(from: []).isEmpty)
    }

    @Test("Blank names are ignored and spaces are trimmed")
    func ignoresBlankNames() {
        #expect(HealthFoodName.make(from: ["  Arroz ", "", "   ", "Farofa"]) == "Arroz, farofa")
    }

    @Test("Names longer than 80 characters are cut with an ellipsis")
    func cutsAtLimit() {
        let names = [
            "Arroz", "Feijão carioca", "Frango grelhado", "Salada verde",
            "Farofa", "Batata cozida", "Legumes no vapor", "Mandioca cozida"
        ]

        let name = HealthFoodName.make(from: names)

        #expect(name.count == 80)
        #expect(name.hasSuffix("…"))
        #expect(name.hasPrefix("Arroz, feijão carioca, frango grelhado, salada verde"))
    }

    @Test("A name of exactly 80 characters is not cut")
    func exactLimitIsKept() {
        let exact = String(repeating: "a", count: 80)

        let name = HealthFoodName.make(from: [exact])

        #expect(name.count == 80)
        #expect(!name.hasSuffix("…"))
    }

    @Test("The cut never ends on a comma or a space before the ellipsis")
    func cutTrimsSeparators() {
        let first = String(repeating: "a", count: 78)

        let name = HealthFoodName.make(from: [first, "Farofa"])

        #expect(name == "A" + String(repeating: "a", count: 77) + "…")
    }

    @Test("The cut keeps composed characters whole (accents and emoji)")
    func cutKeepsGraphemes() {
        let accented = String(repeating: "e\u{301}", count: 100)

        let name = HealthFoodName.make(from: [accented], limit: 10)

        #expect(name.count == 10)
        #expect(name.unicodeScalars.count == 9 * 2 + 1)
        #expect(name.hasSuffix("…"))
    }

    @Test("Lowercases only the first letter of the following names")
    func keepsRestOfFollowingNames() {
        #expect(HealthFoodName.make(from: ["Arroz", "Ovo TACO"]) == "Arroz, ovo TACO")
    }
}
