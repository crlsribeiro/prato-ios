import Testing
@testable import Core

@Suite("PortionSplitter")
struct PortionSplitterTests {
    private let catalog = TestCatalog.ricePlate
    private let plate = [PlateItem(foodID: "rice"), PlateItem(foodID: "beans"), PlateItem(foodID: "chicken")]

    @Test(
        "The parts always add up to the weighed total",
        arguments: [50.0, 482, 1_240, 2_000]
    )
    func partsAddUpToTotal(total: Double) {
        let grams = PortionSplitter.split(totalGrams: total, items: plate, catalog: catalog)

        #expect(isClose(grams.values.reduce(0, +), total))
    }

    @Test("A single food gets the whole weight")
    func singleFoodGetsEverything() {
        let grams = PortionSplitter.split(totalGrams: 482, items: [PlateItem(foodID: "beans")], catalog: catalog)

        #expect(grams == ["beans": 482])
    }

    @Test("The weight is split by typical portion")
    func splitByTypicalPortion() throws {
        let grams = PortionSplitter.split(totalGrams: 482, items: plate, catalog: catalog)

        // Typical portions 120 / 100 / 100 out of 320.
        #expect(isClose(try #require(grams["rice"]), 180.75))
        #expect(isClose(try #require(grams["beans"]), 150.625))
        #expect(isClose(try #require(grams["chicken"]), 150.625))
    }

    @Test("A large portion gets more than a normal one, and a normal more than a small one")
    func portionFactorChangesTheSplit() throws {
        let items = [
            PlateItem(foodID: "beans", portion: .large),
            PlateItem(foodID: "chicken", portion: .normal),
            PlateItem(foodID: "rice", portion: .small)
        ]
        let sameSizeCatalog = TestCatalog(foods: catalog.foods.map {
            TestCatalog.food($0.id, $0.per100g, portion: 100)
        })

        let grams = PortionSplitter.split(totalGrams: 600, items: items, catalog: sameSizeCatalog)

        #expect(isClose(try #require(grams["beans"]), 300))
        #expect(isClose(try #require(grams["chicken"]), 200))
        #expect(isClose(try #require(grams["rice"]), 100))
    }

    @Test("No foods means nothing to split")
    func emptyPlate() {
        #expect(PortionSplitter.split(totalGrams: 482, items: [], catalog: catalog).isEmpty)
    }

    @Test("A food missing from the catalog is left out of the split")
    func unknownFoodIsIgnored() {
        let items = [PlateItem(foodID: "beans"), PlateItem(foodID: "pizza")]

        let grams = PortionSplitter.split(totalGrams: 482, items: items, catalog: catalog)

        #expect(grams == ["beans": 482])
    }

    @Test("The same food twice adds up in a single entry")
    func duplicatedFoodIsMerged() throws {
        let items = [PlateItem(foodID: "beans"), PlateItem(foodID: "beans"), PlateItem(foodID: "chicken")]

        let grams = PortionSplitter.split(totalGrams: 300, items: items, catalog: catalog)

        #expect(isClose(try #require(grams["beans"]), 200))
        #expect(isClose(try #require(grams["chicken"]), 100))
    }

    @Test("The estimated total is the sum of typical portions times their factor")
    func estimatedTotal() {
        let items = [PlateItem(foodID: "rice"), PlateItem(foodID: "beans", portion: .large)]

        let total = PortionSplitter.estimatedTotal(items: items, catalog: catalog)

        #expect(isClose(total, 120 + 150))
    }
}
