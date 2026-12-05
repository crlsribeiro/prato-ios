/// How sure the app is about a number (RN2). The raw value is what gets stored.
public enum Confidence: String, Sendable, Codable, CaseIterable {
    /// No weight: a range from typical portions.
    case photo
    /// Real weight from the scale: a single number.
    case weighed
}

/// Result of the nutrition math for one plate, not rounded.
public struct PlateEstimate: Equatable, Sendable {
    public var confidence: Confidence
    public var totalGrams: Double
    public var itemGrams: [FoodID: Double]
    public var kcal: Double
    public var kcalRange: ClosedRange<Double>
    public var protein: Double
    public var carbs: Double
    public var fat: Double
    /// Margin shown to the user, for example 15 for "±15%".
    public var marginPercent: Int

    public init(
        confidence: Confidence,
        totalGrams: Double,
        itemGrams: [FoodID: Double],
        kcal: Double,
        kcalRange: ClosedRange<Double>,
        protein: Double,
        carbs: Double,
        fat: Double,
        marginPercent: Int
    ) {
        self.confidence = confidence
        self.totalGrams = totalGrams
        self.itemGrams = itemGrams
        self.kcal = kcal
        self.kcalRange = kcalRange
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.marginPercent = marginPercent
    }
}
