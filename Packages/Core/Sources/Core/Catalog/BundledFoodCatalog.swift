import Foundation

/// Curated TACO subset shipped inside the Core package (`Resources/food-catalog.json`).
public struct BundledFoodCatalog: FoodCatalog {
    public enum LoadError: Error, Equatable {
        case missingResource
    }

    /// Citation required by the TACO license ("desde que citada a fonte").
    public let source: String
    public let version: String
    public let foods: [Food]
    public let quickPicks: [Food]
    private let foodsByID: [FoodID: Food]

    public init(source: String, version: String, foods: [Food]) {
        self.source = source
        self.version = version
        self.foods = foods
        quickPicks = foods
            .filter { $0.quickPickRank != nil }
            .sorted { ($0.quickPickRank ?? 0) < ($1.quickPickRank ?? 0) }
        foodsByID = Dictionary(foods.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    public func food(_ id: FoodID) -> Food? {
        foodsByID[id]
    }

    /// Loads the catalog bundled with Core. Pass another bundle only in tests.
    public static func load(from bundle: Bundle? = nil) throws -> BundledFoodCatalog {
        let bundle = bundle ?? .module
        guard let url = bundle.url(forResource: "food-catalog", withExtension: "json") else {
            throw LoadError.missingResource
        }
        return try decode(Data(contentsOf: url))
    }

    static func decode(_ data: Data) throws -> BundledFoodCatalog {
        let file = try JSONDecoder().decode(CatalogFile.self, from: data)
        return BundledFoodCatalog(source: file.source, version: file.version, foods: file.foods)
    }
}

/// Shape of `food-catalog.json`.
private struct CatalogFile: Decodable {
    let source: String
    let version: String
    let foods: [Food]
}
