#if DEBUG
import Core
import Foundation

/// Ready answers instead of the network, for development, previews and tests. It never looks at the photo.
/// The answers are JSON of the contract, so they go through the same reader as the real ones.
struct FakePlateAnalyzer: PlateAnalyzing {
    enum Scenario: Equatable, Sendable {
        case food
        case drink
        case several
        case uncertain
        case notFood
        case unclear
        case failure(PlateAnalysisError)

        /// Launch argument, to see each state in the simulator: `-fakePlate notFood`.
        static var atLaunch: Scenario {
            switch UserDefaults.standard.string(forKey: "fakePlate") {
            case "drink": .drink
            case "uncertain": .uncertain
            case "notFood": .notFood
            case "unclear": .unclear
            case "offline": .failure(.offline)
            case "down": .failure(.providerFailed)
            case "dayLimit": .failure(.deviceLimit)
            default: .several
            }
        }
    }

    let isExample = true
    var scenario = Scenario.atLaunch
    var delay = Duration.seconds(3)
    let table: FoodTable
    let language: FoodLanguage

    func analyze(_ photo: UploadPhoto) async throws(PlateAnalysisError) -> PlateAnalysis {
        do {
            try await Task.sleep(for: delay)
        } catch {
            throw .cancelled
        }
        if case let .failure(error) = scenario { throw error }
        return try PlateAnalysis.decode(Data(json.utf8), table: table, language: language)
    }

    private var json: String {
        switch scenario {
        case .food: Self.plate([Self.cheeseburger])
        case .drink: Self.plate([Self.cola])
        case .several: Self.plate([Self.cheeseburger, Self.fries, Self.sauce, Self.cola])
        case .uncertain: Self.plate([Self.doubt, Self.fries])
        case .notFood: #"{ "status": "not_food", "tableVersion": "1", "items": [] }"#
        case .unclear, .failure: #"{ "status": "unclear", "tableVersion": "1", "items": [] }"#
        }
    }

    private static func plate(_ items: [String]) -> String {
        #"{ "status": "ok", "tableVersion": "1", "items": ["# + items.joined(separator: ",") + "] }"
    }

    private static let cheeseburger = """
    { "foodID": "cheeseburger", "name": "Cheeseburger", "kind": "food", "certainty": "high", "per100g": null,
      "grams": { "low": 170, "mid": 220, "high": 290 },
      "alternatives": [{ "foodID": "veggie-burger", "name": "Veggie burger", "per100g": null,
                         "grams": { "low": 150, "mid": 200, "high": 260 } }] }
    """
    private static let fries = """
    { "foodID": "fries", "name": "French fries", "kind": "food", "certainty": "medium", "per100g": null,
      "grams": { "low": 70, "mid": 110, "high": 160 }, "alternatives": [] }
    """
    private static let sauce = """
    { "foodID": null, "name": "House sauce", "kind": "food", "certainty": "low",
      "grams": { "low": 15, "mid": 30, "high": 50 },
      "per100g": { "kcal": 420, "protein": 1, "carbs": 9, "fat": 42 }, "alternatives": [] }
    """
    private static let cola = """
    { "foodID": "cola", "name": "Cola", "kind": "drink", "certainty": "high", "per100g": null,
      "grams": { "low": 250, "mid": 355, "high": 470 },
      "alternatives": [{ "foodID": "diet-cola", "name": "Diet cola", "per100g": null,
                         "grams": { "low": 250, "mid": 355, "high": 470 } }] }
    """
    private static let doubt = """
    { "foodID": "chicken-sandwich-fried", "name": "Fried chicken sandwich", "kind": "food", "certainty": "low",
      "per100g": null, "grams": { "low": 140, "mid": 190, "high": 260 },
      "alternatives": [
        { "foodID": "fish-sandwich", "name": "Fish sandwich", "per100g": null,
          "grams": { "low": 140, "mid": 185, "high": 250 } },
        { "foodID": null, "name": "Fried tofu sandwich",
          "grams": { "low": 140, "mid": 190, "high": 250 },
          "per100g": { "kcal": 230, "protein": 9, "carbs": 26, "fat": 10 } }] }
    """
}
#endif
