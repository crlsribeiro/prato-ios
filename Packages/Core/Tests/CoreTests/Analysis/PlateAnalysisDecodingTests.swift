import Foundation
import Testing
@testable import Core

@Suite("Plate response, contract version 1")
struct PlateAnalysisDecodingTests {
    private let table: FoodTable

    init() throws {
        table = try FoodTable.load()
    }

    private func decode(_ json: String, language: FoodLanguage = .english) throws -> PlateAnalysis {
        try PlateAnalysis.decode(Data(json.utf8), table: table, language: language)
    }

    /// One item with replaceable parts, so each test shows only what it changes.
    private func response(
        foodID: String = "\"cheeseburger\"",
        name: String = "Cheeseburger",
        kind: String = "food",
        grams: String = #"{ "low": 170, "mid": 220, "high": 290 }"#,
        certainty: String = "high",
        per100g: String = "null",
        alternatives: String = "[]"
    ) -> String {
        """
        { "status": "ok", "tableVersion": "1", "items": [{
          "foodID": \(foodID), "name": "\(name)", "kind": "\(kind)", "grams": \(grams),
          "certainty": "\(certainty)", "per100g": \(per100g), "alternatives": \(alternatives) }] }
        """
    }

    private func firstItem(_ json: String, language: FoodLanguage = .english) throws -> AnalyzedItem {
        guard case let .plate(plate) = try decode(json, language: language) else {
            throw PlateAnalysisError.invalidResponse
        }
        return try #require(plate.items.first)
    }

    @Test("The example of the decision is read, with the table values for the known food")
    func decisionExample() throws {
        let item = try firstItem(response(alternatives: """
        [{ "foodID": null, "name": "Veggie burger", "grams": { "low": 150, "mid": 200, "high": 260 },
           "per100g": { "kcal": 180, "protein": 11, "carbs": 18, "fat": 7 } }]
        """))

        #expect(item.food.foodID == "cheeseburger")
        #expect(item.food.per100g == table.food("cheeseburger")?.per100g)
        #expect(item.food.source == .usda)
        #expect(item.food.grams == GramsRange(low: 170, mid: 220, high: 290))
        #expect(item.kind == .food)
        #expect(item.certainty == .high)
        #expect(item.portion == .normal)
        #expect(item.isIncluded)
        #expect(item.alternatives.map(\.name) == ["Veggie burger"])
        #expect(item.alternatives.first?.foodID == nil)
        #expect(item.alternatives.first?.source == .estimated)
    }

    @Test("A food of the table is named by the table, in the language of the app")
    func tableNameWins() throws {
        let json = response(foodID: "\"apple\"", name: "Fuji apple")

        #expect(try firstItem(json).food.name == "Apple")
        #expect(try firstItem(json, language: .portuguese).food.name == "Maçã")
    }

    @Test("The table also says whether a known food is a drink, like the server does")
    func tableKindWins() throws {
        #expect(try firstItem(response(foodID: "\"cola\"", name: "Cola", kind: "food")).kind == .drink)
        #expect(try firstItem(response(foodID: "\"rice\"", name: "Rice", kind: "drink")).kind == .food)
    }

    @Test("not_food and unclear carry no items")
    func noPlate() throws {
        #expect(try decode(#"{ "status": "not_food", "tableVersion": "1", "items": [] }"#) == .notFood)
        #expect(try decode(#"{ "status": "unclear" }"#) == .unclear)
    }

    @Test("New fields, kinds and certainties do not break the app: the doubt wins")
    func tolerance() throws {
        let item = try firstItem(response(kind: "dessert", certainty: "very_high"))
        #expect(item.kind == .food)
        #expect(item.certainty == .low)

        let short = """
        { "status": "ok", "new": 1, "items": [
          { "foodID": "cola", "name": "Cola", "kind": "drink", "grams": { "low": 1, "mid": 1, "high": 1 } }] }
        """
        let drink = try firstItem(short)
        #expect(drink.kind == .drink)
        #expect(drink.certainty == .low)
        #expect(drink.alternatives.isEmpty)
    }

    @Test("A food newer than the table of the app is used when it brings its own values")
    func newerFood() throws {
        let values = #"{ "kcal": 180, "protein": 11, "carbs": 18, "fat": 7 }"#
        let item = try firstItem(response(foodID: "\"future-food\"", name: "Future", per100g: values))

        #expect(item.food.foodID == nil)
        #expect(item.food.source == .estimated)
        #expect(throws: PlateAnalysisError.invalidResponse) {
            try decode(response(foodID: "\"future-food\"", name: "Future"))
        }
    }

    /// Dropping the item in silence would show fewer calories than the plate has.
    @Test("An impossible portion refuses the whole answer", arguments: [
        #"{ "low": 0, "mid": 10, "high": 20 }"#, #"{ "low": -5, "mid": 10, "high": 20 }"#,
        #"{ "low": 30, "mid": 20, "high": 40 }"#, #"{ "low": 10, "mid": 50, "high": 40 }"#,
        #"{ "low": 10, "mid": 20, "high": 5001 }"#, #"{ "low": 10, "mid": 20 }"#
    ])
    func impossibleGrams(grams: String) {
        #expect(throws: PlateAnalysisError.invalidResponse) { try decode(response(grams: grams)) }
    }

    @Test("Impossible nutrients of a food outside the table refuse the answer", arguments: [
        "null",
        #"{ "kcal": 901, "protein": 0, "carbs": 0, "fat": 100 }"#,
        #"{ "kcal": 100, "protein": 30, "carbs": 30, "fat": 30 }"#,
        #"{ "kcal": 600, "protein": 5, "carbs": 5, "fat": 5 }"#,
        #"{ "kcal": 10, "protein": -5, "carbs": 5, "fat": 1 }"#
    ])
    func impossibleNutrients(per100g: String) {
        #expect(throws: PlateAnalysisError.invalidResponse) {
            try decode(response(foodID: "null", name: "House sauce", per100g: per100g))
        }
    }

    @Test("A drink can have more calories than its macros, because of the alcohol")
    func alcohol() throws {
        let sake = #"{ "kcal": 134, "protein": 0.5, "carbs": 5, "fat": 0 }"#

        #expect(try firstItem(response(foodID: "null", name: "Sake", kind: "drink", per100g: sake)).food.name == "Sake")
        #expect(throws: PlateAnalysisError.invalidResponse) {
            try decode(response(foodID: "null", name: "Sake", kind: "food", per100g: sake))
        }
    }

    @Test("A food without a name refuses the answer")
    func emptyName() {
        let values = #"{ "kcal": 180, "protein": 11, "carbs": 18, "fat": 7 }"#

        #expect(throws: PlateAnalysisError.invalidResponse) {
            try decode(response(foodID: "null", name: "  ", per100g: values))
        }
    }

    @Test("Bad alternatives are left out and only two stay")
    func alternatives() throws {
        let item = try firstItem(response(alternatives: """
        [{ "foodID": "not-in-table", "name": "X", "grams": { "low": 1, "mid": 2, "high": 3 } },
         { "name": "No grams" },
         { "foodID": "hamburger", "name": "Hamburger", "grams": { "low": 1, "mid": 2, "high": 3 } },
         { "foodID": "taco", "name": "Taco", "grams": { "low": 1, "mid": 2, "high": 3 } },
         { "foodID": "burrito", "name": "Burrito", "grams": { "low": 1, "mid": 2, "high": 3 } }]
        """))

        #expect(item.alternatives.map(\.foodID) == ["hamburger", "taco"])
    }

    @Test("Up to 12 items, and ok without items is not an answer")
    func itemCount() throws {
        let item = #"{ "foodID": "apple", "name": "Apple", "grams": { "low": 1, "mid": 2, "high": 3 } }"#
        func plate(of count: Int) -> String {
            "{ \"status\": \"ok\", \"items\": [\(Array(repeating: item, count: count).joined(separator: ","))] }"
        }

        guard case let .plate(full) = try decode(plate(of: 12)) else { throw PlateAnalysisError.invalidResponse }
        #expect(full.items.map(\.id) == Array(0 ..< 12))
        #expect(throws: PlateAnalysisError.invalidResponse) { try decode(plate(of: 13)) }
        #expect(throws: PlateAnalysisError.invalidResponse) { try decode(plate(of: 0)) }
    }

    @Test("Anything else is an invalid answer, never a crash", arguments: [
        "", "<html>", "[]", "{}", #"{ "status": "maybe" }"#, #"{ "status": "ok", "items": 3 }"#
    ])
    func garbage(json: String) {
        #expect(throws: PlateAnalysisError.invalidResponse) { try decode(json) }
    }

    @Test("Each error of the server has its case, and an unknown one is a failure of the service", arguments: [
        ("bad_image", PlateAnalysisError.badImage), ("not_attested", .notAttested), ("device_limit", .deviceLimit),
        ("daily_budget", .dailyBudget), ("provider_failed", .providerFailed), ("timeout", .timeout),
        ("something_new", .providerFailed)
    ])
    func serverErrors(code: String, expected: PlateAnalysisError) {
        #expect(PlateAnalysisError(serverResponse: Data("{ \"error\": \"\(code)\" }".utf8)) == expected)
    }

    @Test("An error page that is not JSON is a failure of the service")
    func unreadableError() {
        #expect(PlateAnalysisError(serverResponse: Data("<html>".utf8)) == .providerFailed)
    }
}
