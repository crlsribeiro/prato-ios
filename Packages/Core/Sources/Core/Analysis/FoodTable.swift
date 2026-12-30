import Foundation

/// Languages with food names in the table.
public enum FoodLanguage: String, Sendable, CaseIterable {
    case english = "en"
    case portuguese = "pt-BR"

    /// English unless the locale is Portuguese, like the rest of the app.
    public init(localeIdentifier: String) {
        self = localeIdentifier.lowercased().hasPrefix("pt") ? .portuguese : .english
    }
}

/// Where the nutrients of a food came from. The raw value is what gets stored.
public enum FoodSource: String, Sendable, Codable {
    case usda
    case taco
    /// Not in the table: the values are a guess of the photo service.
    case estimated
}

public enum FoodKind: String, Sendable, Codable {
    case food
    case drink
}

/// A food or drink of `food-table.json`.
public struct TableFood: Identifiable, Equatable, Sendable, Decodable {
    public let id: FoodID
    public let kind: FoodKind
    public let source: FoodSource
    /// FNDDS food code or TACO item number.
    public let sourceCode: String
    public let sourceDescription: String
    public let per100g: NutrientsPer100g
    /// Grams of alcohol per 100 g. It explains calories that the macros do not.
    public let alcoholPer100g: Double?
    /// Usual portion, used when the user adds a food that the photo missed.
    public let portionGrams: Double
    private let name: [String: String]

    public func name(in language: FoodLanguage) -> String {
        name[language.rawValue] ?? ""
    }
}

/// The foods the app and the server share. Built by `tools/food-table/build_food_table.py`.
public struct FoodTable: Sendable {
    public enum LoadError: Error {
        case missingResource
    }

    public let version: String
    /// Citation of each source, by `FoodSource` raw value.
    public let sources: [String: String]
    public let foods: [TableFood]
    private let foodsByID: [FoodID: TableFood]

    public func food(_ id: FoodID) -> TableFood? {
        foodsByID[id]
    }

    public static func load() throws -> FoodTable {
        guard let url = Bundle.module.url(forResource: "food-table", withExtension: "json") else {
            throw LoadError.missingResource
        }
        let file = try JSONDecoder().decode(File.self, from: Data(contentsOf: url))
        return FoodTable(
            version: file.version,
            sources: file.sources,
            foods: file.foods,
            foodsByID: Dictionary(file.foods.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        )
    }

    private struct File: Decodable {
        let version: String
        let sources: [String: String]
        let foods: [TableFood]
    }
}
