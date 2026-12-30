import Foundation
import Testing
@testable import Core

@Suite("Analyzed plate: calories and corrections")
struct AnalyzedPlateTests {
    /// 200 kcal per 100 g, 100 / 200 / 300 g.
    private let burger = FoodCandidate(
        foodID: "cheeseburger",
        name: "Cheeseburger",
        grams: .init(low: 100, mid: 200, high: 300),
        per100g: .init(kcal: 200, protein: 10, carbs: 20, fat: 9),
        source: .usda
    )
    /// 100 kcal per 100 g, 50 / 100 / 200 g.
    private let veggie = FoodCandidate(
        foodID: nil,
        name: "Veggie burger",
        grams: .init(low: 50, mid: 100, high: 200),
        per100g: .init(kcal: 100, protein: 5, carbs: 10, fat: 4),
        source: .estimated
    )
    /// 40 kcal per 100 g, 300 / 350 / 400 g.
    private let cola = FoodCandidate(
        foodID: "cola",
        name: "Cola",
        grams: .init(low: 300, mid: 350, high: 400),
        per100g: .init(kcal: 40, protein: 0, carbs: 10, fat: 0),
        source: .usda
    )

    private func makePlate() -> AnalyzedPlate {
        AnalyzedPlate(items: [
            AnalyzedItem(id: 0, kind: .food, certainty: .low, food: burger, alternatives: [veggie]),
            AnalyzedItem(id: 1, kind: .drink, certainty: .high, food: cola)
        ])
    }

    @Test("The total is the middle of each food, and the range adds the lows and the highs")
    func total() {
        let total = makePlate().total

        // Burger 200, 400 or 600 kcal; cola 120, 140 or 160.
        #expect(total.kcal == 540)
        #expect(total.kcalRange == 320 ... 760)
        #expect(total.protein == 20)
        #expect(total.carbs == 75)
        #expect(total.fat == 18)
    }

    @Test("Little, normal and a lot use the low, mid and high of the food", arguments: [
        (Portion.small, 200.0), (.normal, 400), (.large, 600)
    ])
    func portion(portion: Portion, kcal: Double) {
        var plate = makePlate()

        plate.setPortion(portion, for: 0)

        #expect(plate.items[0].kcal == kcal)
        #expect(plate.total.kcal == kcal + 140)
        #expect(plate.total.kcalRange == 320 ... 760)
    }

    @Test("Swapping uses the values of the alternative, keeps the portion, ends the doubt and can be undone")
    func swap() {
        var plate = makePlate()
        plate.setPortion(.large, for: 0)

        plate.chooseAlternative(at: 0, for: 0)

        #expect(plate.items[0].food == veggie)
        #expect(plate.items[0].alternatives == [burger])
        #expect(plate.items[0].kcal == 200)
        #expect(plate.items[0].certainty == .high)

        plate.chooseAlternative(at: 0, for: 0)
        #expect(plate.items[0].food == burger)
    }

    @Test("A food taken out leaves the total and can come back as it was")
    func exclude() {
        var plate = makePlate()
        plate.setPortion(.large, for: 0)

        plate.setIncluded(false, for: 0)
        #expect(plate.total.kcal == 140)
        #expect(plate.includedItems.map(\.id) == [1])

        plate.setIncluded(true, for: 0)
        #expect(plate.total.kcal == 740)
    }

    @Test("Without any food the total is zero")
    func emptyPlate() {
        var plate = makePlate()
        plate.setIncluded(false, for: 0)
        plate.setIncluded(false, for: 1)

        #expect(plate.total == PlateTotal(kcal: 0, kcalRange: 0 ... 0, protein: 0, carbs: 0, fat: 0))
        #expect(plate.includedItems.isEmpty)
    }

    @Test("A food added from the table uses its usual portion, with half and one and a half as limits")
    func add() throws {
        let coffee = try #require(try FoodTable.load().food("coffee-black"))
        var plate = makePlate()

        plate.add(coffee, language: .portuguese)

        let added = try #require(plate.items.last)
        #expect(added.id == 2)
        #expect(added.kind == .drink)
        #expect(added.food.name == "Café preto")
        #expect(added.food.grams.mid == coffee.portionGrams)
        #expect(added.food.grams.low == coffee.portionGrams * 0.5)
        #expect(added.food.grams.high == coffee.portionGrams * 1.5)
        #expect(added.certainty == .high)
    }

    @Test("An unknown item or alternative changes nothing")
    func unknownTargets() {
        var plate = makePlate()

        plate.setPortion(.large, for: 9)
        plate.setIncluded(false, for: 9)
        plate.chooseAlternative(at: 5, for: 0)
        plate.chooseAlternative(at: -1, for: 0)

        #expect(plate == makePlate())
    }

    @Test("The saved meal keeps the numbers, the names and the origin of what was confirmed")
    func mealRecord() {
        var plate = makePlate()
        plate.chooseAlternative(at: 0, for: 0)
        plate.setPortion(.large, for: 0)

        let meal = MealRecord(id: UUID(), takenAt: Date(timeIntervalSince1970: 0), plate: plate, tableVersion: "1")

        #expect(meal.kcal == 340)
        #expect(meal.kcalLow == 170)
        #expect(meal.kcalHigh == 360)
        #expect(meal.confidence == .photo)
        #expect(meal.weighedGrams == nil)
        #expect(meal.catalogVersion == "1")
        #expect(meal.items == [
            .init(
                foodID: .outsideTable, portion: .large, grams: 200,
                name: "Veggie burger", per100g: veggie.per100g, source: .estimated
            ),
            .init(foodID: "cola", portion: .normal, grams: 350, name: "Cola", per100g: cola.per100g, source: .usda)
        ])
    }

    @Test("A food taken out is not saved")
    func excludedIsNotSaved() {
        var plate = makePlate()
        plate.setIncluded(false, for: 0)

        let meal = MealRecord(id: UUID(), takenAt: Date(timeIntervalSince1970: 0), plate: plate, tableVersion: "1")

        #expect(meal.items.map(\.foodID) == ["cola"])
        #expect(meal.kcal == 140)
    }

    @Test("A plate can start empty and get its foods from the table")
    func startsEmpty() throws {
        let coffee = try #require(try FoodTable.load().food("coffee-black"))
        var plate = AnalyzedPlate()
        #expect(plate.includedItems.isEmpty)

        plate.add(coffee, language: .english)

        #expect(plate.includedItems.map(\.food.name) == ["Black coffee"])
    }

    @Test("The spoken numbers of a plate are rounded like the others")
    func summary() {
        let summary = SpokenSummary(makePlate().total)

        #expect(summary.confidence == .photo)
        #expect(summary.kcal == 540)
        #expect(summary.kcalLow == 320)
        #expect(summary.kcalHigh == 760)
        #expect(summary.protein == 20)
        #expect(summary.carbs == 75)
        #expect(summary.fat == 18)
    }
}
