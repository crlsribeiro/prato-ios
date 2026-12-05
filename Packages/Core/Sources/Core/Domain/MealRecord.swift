import Foundation

/// A confirmed meal as it is saved. The numbers are a snapshot (D7): updating the
/// catalog never changes old meals, and `catalogVersion` records where they came from (RN5).
public struct MealRecord: Identifiable, Equatable, Sendable {
    public struct Item: Equatable, Sendable {
        public var foodID: FoodID
        public var portion: Portion
        public var grams: Double

        public init(foodID: FoodID, portion: Portion, grams: Double) {
            self.foodID = foodID
            self.portion = portion
            self.grams = grams
        }
    }

    public var id: UUID
    /// When the photo was taken; decides the day of the meal (RN16).
    public var takenAt: Date
    public var confidence: Confidence
    public var weighedGrams: Int?
    public var kcal: Double
    public var kcalLow: Double
    public var kcalHigh: Double
    public var protein: Double
    public var carbs: Double
    public var fat: Double
    public var items: [Item]
    public var catalogVersion: String
    /// Small JPEG (256 px) shown in the day list. The original photo is never stored (RN19).
    public var thumbnailJPEG: Data?

    public init(
        id: UUID,
        takenAt: Date,
        confidence: Confidence,
        weighedGrams: Int?,
        kcal: Double,
        kcalLow: Double,
        kcalHigh: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        items: [Item],
        catalogVersion: String,
        thumbnailJPEG: Data? = nil
    ) {
        self.id = id
        self.takenAt = takenAt
        self.confidence = confidence
        self.weighedGrams = weighedGrams
        self.kcal = kcal
        self.kcalLow = kcalLow
        self.kcalHigh = kcalHigh
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.items = items
        self.catalogVersion = catalogVersion
        self.thumbnailJPEG = thumbnailJPEG
    }

    /// Builds the record from what the user confirmed on the plate screen.
    public init(
        id: UUID,
        takenAt: Date,
        items: [PlateItem],
        estimate: PlateEstimate,
        catalogVersion: String,
        thumbnailJPEG: Data? = nil
    ) {
        self.init(
            id: id,
            takenAt: takenAt,
            confidence: estimate.confidence,
            weighedGrams: estimate.confidence == .weighed ? Int(estimate.totalGrams.rounded()) : nil,
            kcal: estimate.kcal,
            kcalLow: estimate.kcalRange.lowerBound,
            kcalHigh: estimate.kcalRange.upperBound,
            protein: estimate.protein,
            carbs: estimate.carbs,
            fat: estimate.fat,
            items: items.map { item in
                Item(foodID: item.foodID, portion: item.portion, grams: estimate.itemGrams[item.foodID] ?? 0)
            },
            catalogVersion: catalogVersion,
            thumbnailJPEG: thumbnailJPEG
        )
    }
}
