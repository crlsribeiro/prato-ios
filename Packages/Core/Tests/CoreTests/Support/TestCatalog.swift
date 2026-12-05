@testable import Core

/// Small in-memory catalog with known TACO values, independent of the bundled JSON curation.
struct TestCatalog: FoodCatalog {
    let version = "test-1"
    let foods: [Food]

    var quickPicks: [Food] {
        foods
    }

    func food(_ id: FoodID) -> Food? {
        foods.first { $0.id == id }
    }

    /// Rice (TACO 3), carioca beans (TACO 561) and grilled chicken breast (TACO 410).
    static let ricePlate = TestCatalog(foods: [
        food("rice", NutrientsPer100g(kcal: 128, protein: 2.5, carbs: 28.1, fat: 0.2), portion: 120),
        food("beans", NutrientsPer100g(kcal: 76, protein: 4.8, carbs: 13.6, fat: 0.5), portion: 100),
        food("chicken", NutrientsPer100g(kcal: 159, protein: 32.0, carbs: 0, fat: 2.5), portion: 100)
    ])

    static func food(_ id: FoodID, _ per100g: NutrientsPer100g, portion: Double) -> Food {
        Food(
            id: id,
            nameKey: "food.\(id.rawValue)",
            group: .base,
            tacoNumber: 1,
            tacoDescription: id.rawValue,
            per100g: per100g,
            typicalPortionGrams: portion
        )
    }
}

/// Compares doubles produced by the nutrition math.
func isClose(_ lhs: Double, _ rhs: Double, tolerance: Double = 0.001) -> Bool {
    abs(lhs - rhs) <= tolerance
}
