import Testing
@testable import Core

@Suite("NutritionCalculator (RN3, RN4)")
struct NutritionCalculatorTests {
    private let calculator = NutritionCalculator(catalog: TestCatalog.ricePlate)
    private let plate = [PlateItem(foodID: "rice"), PlateItem(foodID: "beans"), PlateItem(foodID: "chicken")]

    @Test("Rice, beans and chicken weighing 482 g give the known values", .tags(.acceptance))
    func weighedPlateKnownValues() throws {
        let estimate = try calculator.estimate(items: plate, weighedGrams: 482)

        // 180.75 g rice + 150.625 g beans + 150.625 g chicken, TACO values per 100 g.
        #expect(estimate.confidence == .weighed)
        #expect(estimate.totalGrams == 482)
        #expect(isClose(estimate.kcal, 585.328_75))
        #expect(isClose(estimate.protein, 59.948_75))
        #expect(isClose(estimate.carbs, 71.275_75))
        #expect(isClose(estimate.fat, 4.880_25))
    }

    @Test("With weight, the margin is 15% around a single number (RN4)")
    func weighedMarginIsFifteenPercent() throws {
        let estimate = try calculator.estimate(items: plate, weighedGrams: 482)

        #expect(estimate.marginPercent == 15)
        #expect(isClose(estimate.kcalRange.lowerBound, estimate.kcal * 0.85))
        #expect(isClose(estimate.kcalRange.upperBound, estimate.kcal * 1.15))
    }

    @Test("Without weight, the estimate uses typical portions and a 30% range (RN3)")
    func photoOnlyUsesTypicalPortionsAndWiderRange() throws {
        let estimate = try calculator.estimate(items: plate, weighedGrams: nil)

        #expect(estimate.confidence == .photo)
        #expect(estimate.totalGrams == 320)
        #expect(estimate.marginPercent == 30)
        #expect(isClose(estimate.kcalRange.lowerBound, estimate.kcal * 0.7))
        #expect(isClose(estimate.kcalRange.upperBound, estimate.kcal * 1.3))
    }

    @Test("The grams per food add up to the weighed total")
    func itemGramsAddUp() throws {
        let estimate = try calculator.estimate(items: plate, weighedGrams: 482)

        #expect(isClose(estimate.itemGrams.values.reduce(0, +), 482))
    }

    @Test("Custom margins are respected")
    func customMargins() throws {
        let margins = EstimateMargins(weighed: 0.2, photo: 0.4)
        let wide = NutritionCalculator(catalog: TestCatalog.ricePlate, margins: margins)

        #expect(try wide.estimate(items: plate, weighedGrams: 482).marginPercent == 20)
        #expect(try wide.estimate(items: plate, weighedGrams: nil).marginPercent == 40)
    }

    @Test("An empty plate is an error, never a made-up number")
    func emptyPlateThrows() {
        #expect(throws: CalculationError.noItems) {
            try calculator.estimate(items: [], weighedGrams: 482)
        }
    }

    @Test("A food missing from the catalog is reported by id")
    func unknownFoodThrows() {
        let items = [PlateItem(foodID: "rice"), PlateItem(foodID: "pizza")]

        #expect(throws: CalculationError.unknownFood("pizza")) {
            try calculator.estimate(items: items, weighedGrams: 482)
        }
    }

    @Test("A bigger portion of the same plate changes the split but not the weighed total")
    func portionChangeKeepsTotal() throws {
        let normal = try calculator.estimate(items: plate, weighedGrams: 482)
        let moreRice = try calculator.estimate(
            items: [PlateItem(foodID: "rice", portion: .large), plate[1], plate[2]],
            weighedGrams: 482
        )

        #expect(moreRice.totalGrams == normal.totalGrams)
        #expect(try #require(moreRice.itemGrams["rice"]) > #require(normal.itemGrams["rice"]))
    }
}
