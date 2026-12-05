import Foundation
import Testing
@testable import Core

/// Guards the curated TACO subset bundled in `food-catalog.json` (RN5).
@Suite("Food catalog integrity (RN5)")
struct FoodCatalogIntegrityTests {
    private let catalog: BundledFoodCatalog

    init() throws {
        catalog = try BundledFoodCatalog.load()
    }

    @Test("The catalog loads from the package bundle with about 30 foods")
    func catalogLoads() {
        #expect((25 ... 40).contains(catalog.foods.count))
    }

    @Test("The catalog records its version and cites the TACO source")
    func versionAndSourceArePresent() {
        #expect(!catalog.version.isEmpty)
        #expect(catalog.source.contains("TACO"))
        #expect(catalog.source.contains("NEPA"))
    }

    @Test("Food ids are unique")
    func idsAreUnique() {
        let ids = catalog.foods.map(\.id)

        #expect(Set(ids).count == ids.count)
    }

    @Test("Name keys are unique and live in the food namespace")
    func nameKeysAreUniqueAndNamespaced() {
        let keys = catalog.foods.map(\.nameKey)

        #expect(Set(keys).count == keys.count)
        #expect(keys.allSatisfy { $0.hasPrefix("food.") })
    }

    @Test("There are 12 quick picks ranked 1 to 12 with no gaps, in order")
    func quickPicksAreRankedWithoutGaps() {
        let ranks = catalog.quickPicks.map(\.quickPickRank)

        #expect(ranks == (1 ... 12).map { Optional($0) })
    }

    @Test("Every food has a positive typical portion and non-negative nutrients")
    func valuesAreInRange() {
        for food in catalog.foods {
            #expect(food.typicalPortionGrams > 0, "\(food.id.rawValue)")
            #expect(food.per100g.kcal > 0, "\(food.id.rawValue)")
            #expect(food.per100g.protein >= 0, "\(food.id.rawValue)")
            #expect(food.per100g.carbs >= 0, "\(food.id.rawValue)")
            #expect(food.per100g.fat >= 0, "\(food.id.rawValue)")
        }
    }

    @Test("Every food is traceable to a TACO item")
    func foodsAreTraceable() {
        for food in catalog.foods {
            #expect((1 ... 597).contains(food.tacoNumber), "\(food.id.rawValue)")
            #expect(!food.tacoDescription.isEmpty, "\(food.id.rawValue)")
        }
    }

    /// Catches typos: energy must match 4 kcal/g of protein and carbs and 9 kcal/g of fat.
    /// The 5 kcal floor covers leafy greens, where TACO carbs include fiber and rounding dominates.
    @Test("Calories match protein, carbs and fat (Atwater)")
    func caloriesMatchMacros() {
        for food in catalog.foods {
            let nutrients = food.per100g
            let atwater = 4 * nutrients.protein + 4 * nutrients.carbs + 9 * nutrients.fat
            let tolerance = max(nutrients.kcal * 0.15, 5)

            #expect(abs(nutrients.kcal - atwater) <= tolerance, "\(food.id.rawValue): \(nutrients.kcal) vs \(atwater)")
        }
    }

    @Test("Looking up a food by id returns it, and an unknown id returns nil")
    func lookupById() {
        #expect(catalog.food("rice")?.tacoNumber == 3)
        #expect(catalog.food("pizza") == nil)
    }

    @Test("The rice reference value matches TACO item 3")
    func riceMatchesTaco() throws {
        let rice = try #require(catalog.food("rice"))

        #expect(rice.per100g == NutrientsPer100g(kcal: 128, protein: 2.5, carbs: 28.1, fat: 0.2))
    }

    @Test("Every group has at least one food")
    func everyGroupHasFoods() {
        for group in FoodGroup.allCases {
            #expect(catalog.foods.contains { $0.group == group }, "\(group)")
        }
    }

    @Test("Invalid JSON throws instead of loading an empty catalog")
    func invalidJSONThrows() {
        #expect(throws: (any Error).self) {
            try BundledFoodCatalog.decode(Data("{\"foods\": 1}".utf8))
        }
    }
}
