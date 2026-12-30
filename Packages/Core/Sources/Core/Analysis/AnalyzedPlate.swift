/// Grams the photo service saw: little, most likely and a lot. Never shown to the user.
public struct GramsRange: Equatable, Sendable {
    public static let maximum = 5000.0

    public let low: Double
    public let mid: Double
    public let high: Double

    var isValid: Bool {
        low > 0 && low <= mid && mid <= high && high <= Self.maximum
    }

    public subscript(portion: Portion) -> Double {
        switch portion {
        case .small: low
        case .normal: mid
        case .large: high
        }
    }
}

/// What a food on the photo may be, with everything needed to count it without asking the service again.
public struct FoodCandidate: Equatable, Sendable {
    /// `nil` when the food is not in the table.
    public let foodID: FoodID?
    /// In the language of the app.
    public let name: String
    public let grams: GramsRange
    public let per100g: NutrientsPer100g
    public let source: FoodSource
}

public enum Certainty: String, Sendable {
    case high
    case medium
    case low
}

/// One food of the analyzed plate, with the corrections of the user.
public struct AnalyzedItem: Identifiable, Equatable, Sendable {
    public let id: Int
    public let kind: FoodKind
    public internal(set) var certainty: Certainty
    public internal(set) var food: FoodCandidate
    /// Up to 2 other foods it may be.
    public internal(set) var alternatives: [FoodCandidate] = []
    public internal(set) var portion: Portion = .normal
    public internal(set) var isIncluded = true

    /// Calories with the chosen portion.
    public var kcal: Double {
        food.per100g.kcal * food.grams[portion] / 100
    }
}

/// Calories and macros of a plate, not rounded.
public struct PlateTotal: Equatable, Sendable {
    public let kcal: Double
    /// Sum of the `low` and sum of the `high` of each food, whatever the chosen portion.
    public let kcalRange: ClosedRange<Double>
    public let protein: Double
    public let carbs: Double
    public let fat: Double
}

/// The foods seen on a photo. Every correction changes the total right away, without the network.
/// An unknown item or alternative changes nothing.
public struct AnalyzedPlate: Equatable, Sendable {
    public private(set) var items: [AnalyzedItem]

    /// The foods that count and that are saved.
    public var includedItems: [AnalyzedItem] {
        items.filter(\.isIncluded)
    }

    public var total: PlateTotal {
        let included = includedItems
        func sum(_ value: (AnalyzedItem) -> Double) -> Double {
            included.reduce(0) { $0 + value($1) }
        }
        return PlateTotal(
            kcal: sum(\.kcal),
            kcalRange: sum { $0.food.per100g.kcal * $0.food.grams.low / 100 }
                ... sum { $0.food.per100g.kcal * $0.food.grams.high / 100 },
            protein: sum { $0.food.per100g.protein * $0.food.grams[$0.portion] / 100 },
            carbs: sum { $0.food.per100g.carbs * $0.food.grams[$0.portion] / 100 },
            fat: sum { $0.food.per100g.fat * $0.food.grams[$0.portion] / 100 }
        )
    }

    public mutating func setPortion(_ portion: Portion, for id: AnalyzedItem.ID) {
        update(id) { $0.portion = portion }
    }

    public mutating func setIncluded(_ isIncluded: Bool, for id: AnalyzedItem.ID) {
        update(id) { $0.isIncluded = isIncluded }
    }

    /// The previous food takes the place of the alternative, so the swap can be undone.
    /// The user answered, so there is no more doubt about this item.
    public mutating func chooseAlternative(at index: Int, for id: AnalyzedItem.ID) {
        update(id) { item in
            guard item.alternatives.indices.contains(index) else { return }
            let previous = item.food
            item.food = item.alternatives[index]
            item.alternatives[index] = previous
            item.certainty = .high
        }
    }

    /// Adds a food that the photo missed, with its usual portion.
    public mutating func add(_ food: TableFood, language: FoodLanguage) {
        let grams = GramsRange(
            low: food.portionGrams * Portion.small.factor,
            mid: food.portionGrams,
            high: food.portionGrams * Portion.large.factor
        )
        items.append(AnalyzedItem(
            id: (items.map(\.id).max() ?? -1) + 1,
            kind: food.kind,
            certainty: .high,
            food: FoodCandidate(food, grams: grams, language: language)
        ))
    }

    private mutating func update(_ id: AnalyzedItem.ID, _ change: (inout AnalyzedItem) -> Void) {
        guard let index = items.firstIndex(where: { $0.id == id }) else { return }
        change(&items[index])
    }
}

public extension AnalyzedPlate {
    /// Without a photo analysis: the user adds the foods.
    init() {
        self.init(items: [])
    }
}

extension FoodCandidate {
    init(_ food: TableFood, grams: GramsRange, language: FoodLanguage) {
        self.init(
            foodID: food.id,
            name: food.name(in: language),
            grams: grams,
            per100g: food.per100g,
            source: food.source
        )
    }
}
