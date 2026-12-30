/// Stable identifier of a food (for example `rice` or `beans-carioca`).
/// It is the key for the catalog, the stored meal items and the photo recognizer.
public struct FoodID: RawRepresentable, Hashable, Sendable, Codable, ExpressibleByStringLiteral {
    /// A food the photo service named and that is not in the table. The saved item has its name and values.
    public static let outsideTable: FoodID = "outside-table"

    public let rawValue: String

    public init(rawValue: String) {
        self.rawValue = rawValue
    }

    public init(stringLiteral value: String) {
        rawValue = value
    }
}

/// Groups used by the "Add food" sheet.
public enum FoodGroup: String, Sendable, Codable, CaseIterable {
    case base
    case meat
    case sides
    case salads
}

/// Nutrients per 100 g of the ready-to-eat food.
public struct NutrientsPer100g: Equatable, Sendable, Codable {
    public var kcal: Double
    public var protein: Double
    public var carbs: Double
    public var fat: Double

    public init(kcal: Double, protein: Double, carbs: Double, fat: Double) {
        self.kcal = kcal
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
    }
}

/// A food the user can put on the plate, with values from the TACO table.
public struct Food: Identifiable, Equatable, Sendable, Codable {
    public let id: FoodID
    /// String Catalog key with the display name.
    public let nameKey: String
    public let group: FoodGroup
    /// Item number in TACO, 4th edition.
    public let tacoNumber: Int
    /// Exact TACO description, kept for traceability.
    public let tacoDescription: String
    public let per100g: NutrientsPer100g
    /// Usual serving in a pay-by-weight restaurant, used to split the weighed total.
    public let typicalPortionGrams: Double
    /// Position (1...12) in the first grid of chips, or `nil` when the food is only in "More".
    public let quickPickRank: Int?

    public init(
        id: FoodID,
        nameKey: String,
        group: FoodGroup,
        tacoNumber: Int,
        tacoDescription: String,
        per100g: NutrientsPer100g,
        typicalPortionGrams: Double,
        quickPickRank: Int? = nil
    ) {
        self.id = id
        self.nameKey = nameKey
        self.group = group
        self.tacoNumber = tacoNumber
        self.tacoDescription = tacoDescription
        self.per100g = per100g
        self.typicalPortionGrams = typicalPortionGrams
        self.quickPickRank = quickPickRank
    }
}
