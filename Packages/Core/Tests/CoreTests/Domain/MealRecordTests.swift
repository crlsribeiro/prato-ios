import Foundation
import Testing
@testable import Core

@Suite("MealRecord")
struct MealRecordTests {
    private let takenAt = Date(timeIntervalSince1970: 1_780_000_000)
    private let id = UUID(uuidString: "6F1C2E1A-0000-4000-8000-000000000001") ?? UUID()
    private let items = [PlateItem(foodID: "rice"), PlateItem(foodID: "beans", portion: .large)]

    @Test("A weighed meal keeps a snapshot of the numbers and the catalog version (D7)")
    func weighedSnapshot() {
        let estimate = makeEstimate(confidence: .weighed, totalGrams: 482)

        let meal = MealRecord(id: id, takenAt: takenAt, items: items, estimate: estimate, catalogVersion: "v1")

        #expect(meal.id == id)
        #expect(meal.takenAt == takenAt)
        #expect(meal.confidence == .weighed)
        #expect(meal.weighedGrams == 482)
        #expect(meal.kcal == 640)
        #expect(meal.kcalLow == 544)
        #expect(meal.kcalHigh == 736)
        #expect(meal.protein == 38)
        #expect(meal.carbs == 72)
        #expect(meal.fat == 21)
        #expect(meal.catalogVersion == "v1")
        #expect(meal.thumbnailJPEG == nil)
    }

    @Test("Items keep their order, portion and grams from the estimate")
    func itemsKeepPortionAndGrams() {
        let estimate = makeEstimate(confidence: .weighed, totalGrams: 482)

        let meal = MealRecord(id: id, takenAt: takenAt, items: items, estimate: estimate, catalogVersion: "v1")

        #expect(meal.items == [
            MealRecord.Item(foodID: "rice", portion: .normal, grams: 200),
            MealRecord.Item(foodID: "beans", portion: .large, grams: 282)
        ])
    }

    @Test("A photo-only meal has no weighed grams")
    func photoOnlyHasNoWeight() {
        let estimate = makeEstimate(confidence: .photo, totalGrams: 320)

        let meal = MealRecord(id: id, takenAt: takenAt, items: items, estimate: estimate, catalogVersion: "v1")

        #expect(meal.confidence == .photo)
        #expect(meal.weighedGrams == nil)
    }

    @Test("A food that was saved with a name uses it; the others are looked up, and unknown ones are left out")
    func foodNames() {
        var meal = MealRecord(
            id: id, takenAt: takenAt, items: items + [PlateItem(foodID: "gone")],
            estimate: makeEstimate(confidence: .photo, totalGrams: 320), catalogVersion: "v1"
        )
        meal.items.insert(.init(foodID: .outsideTable, portion: .normal, grams: 30, name: "House sauce"), at: 1)

        let names = meal.foodNames { ids in ids.compactMap { ["rice": "Arroz", "beans": "Feijão"][$0] } }

        #expect(names == ["Arroz", "House sauce", "Feijão"])
    }

    private func makeEstimate(confidence: Confidence, totalGrams: Double) -> PlateEstimate {
        PlateEstimate(
            confidence: confidence,
            totalGrams: totalGrams,
            itemGrams: ["rice": 200, "beans": 282],
            kcal: 640,
            kcalRange: 544 ... 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            marginPercent: 15
        )
    }
}
