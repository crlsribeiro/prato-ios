import Foundation
import Testing
@testable import Core

/// Guards `food-table.json`, the foods the app and the server share (so-a-foto).
@Suite("Food table")
struct FoodTableTests {
    private let table: FoodTable

    init() throws {
        table = try FoodTable.load()
    }

    @Test("The table has the USDA foods and every TACO food the app already had")
    func contents() throws {
        let taco = table.foods.filter { $0.source == .taco }
        let catalog = try BundledFoodCatalog.load()

        #expect((230 ... 280).contains(table.foods.count { $0.source == .usda }))
        #expect(taco.map(\.id) == catalog.foods.map(\.id))
        #expect(taco.map(\.per100g) == catalog.foods.map(\.per100g))
        #expect(table.foods.count == table.foods.count { $0.source == .usda } + taco.count)
        #expect(table.foods.contains { $0.kind == .drink })
    }

    @Test("The version is present and both sources are cited")
    func versionAndSources() {
        #expect(table.version == "1")
        #expect(table.sources["usda"]?.contains("FNDDS") == true)
        #expect(table.sources["taco"]?.contains("NEPA") == true)
    }

    @Test("Ids are unique, and so are the names in each language")
    func uniqueness() {
        #expect(Set(table.foods.map(\.id)).count == table.foods.count)
        for language in FoodLanguage.allCases {
            #expect(Set(table.foods.map { $0.name(in: language).lowercased() }).count == table.foods.count)
        }
    }

    /// The service only sees the English name, so a short name would hide what the numbers are about.
    @Test("A TACO food that has a similar one in the table says how it was made", arguments: [
        ("pasta", "Brazilian spaghetti Bolognese", "Macarrão à bolonhesa"),
        ("potato", "Boiled potato", "Batata cozida"),
        ("egg", "Boiled egg", "Ovo cozido"),
        ("chicken-thigh", "Cooked chicken drumstick", "Coxa de frango cozida")
    ])
    func clearNames(id: FoodID, english: String, portuguese: String) {
        #expect(table.food(id)?.name(in: .english) == english)
        #expect(table.food(id)?.name(in: .portuguese) == portuguese)
    }

    @Test("Every food has an id in kebab-case, both names, an official code and a usual portion")
    func requiredFields() {
        for food in table.foods {
            #expect(food.id.rawValue.allSatisfy { "abcdefghijklmnopqrstuvwxyz0123456789-".contains($0) }, "\(food.id)")
            for language in FoodLanguage.allCases {
                #expect(!food.name(in: language).trimmingCharacters(in: .whitespaces).isEmpty, "\(food.id)")
            }
            #expect(!food.sourceCode.isEmpty && !food.sourceDescription.isEmpty, "\(food.id)")
            #expect(food.portionGrams > 0 && food.portionGrams <= 1000, "\(food.id)")
        }
    }

    /// 4 kcal/g of protein and carbs, 9 of fat, 7 of alcohol. The USDA uses its own factor for each food,
    /// so vegetables, whose carbs are partly fiber, drift a little.
    @Test("Calories match the macros and the alcohol")
    func caloriesMatchMacros() {
        for food in table.foods {
            let nutrients = food.per100g
            let expected = 4 * nutrients.protein + 4 * nutrients.carbs + 9 * nutrients.fat
                + 7 * (food.alcoholPer100g ?? 0)

            #expect(abs(nutrients.kcal - expected) <= max(nutrients.kcal * 0.2, 8), "\(food.id): \(expected)")
            #expect(nutrients.isPlausible(kind: food.kind), "\(food.id)")
        }
    }

    @Test("A few values match what the USDA publishes")
    func officialValues() {
        #expect(table.food("cheeseburger")?.sourceCode == "27510155")
        #expect(table.food("cheeseburger")?.per100g == .init(kcal: 296, protein: 17.9, carbs: 18.7, fat: 16.2))
        #expect(table.food("cola")?.per100g == .init(kcal: 42, protein: 0, carbs: 10.4, fat: 0.25))
        #expect(table.food("beer")?.alcoholPer100g == 3.9)
        #expect(table.food("not-a-food") == nil)
    }

    @Test("The language follows the locale, with English as the default", arguments: [
        ("pt-BR", FoodLanguage.portuguese), ("pt_PT", .portuguese), ("en-US", .english), ("es-MX", .english)
    ])
    func language(identifier: String, expected: FoodLanguage) {
        #expect(FoodLanguage(localeIdentifier: identifier) == expected)
    }
}
