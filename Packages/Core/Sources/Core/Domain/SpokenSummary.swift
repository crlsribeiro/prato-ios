/// The numbers the app says out loud (RN9): calories to the nearest ten, macros in whole grams.
/// The sentence itself comes from the String Catalog in the app (`speech.weighed`, `speech.photo`).
public struct SpokenSummary: Equatable, Sendable {
    public let confidence: Confidence
    public let kcal: Int
    public let kcalLow: Int
    public let kcalHigh: Int
    public let protein: Int
    public let carbs: Int
    public let fat: Int

    public init(_ estimate: PlateEstimate) {
        confidence = estimate.confidence
        kcal = Self.nearestTen(estimate.kcal)
        kcalLow = Self.nearestTen(estimate.kcalRange.lowerBound)
        kcalHigh = Self.nearestTen(estimate.kcalRange.upperBound)
        protein = Int(estimate.protein.rounded())
        carbs = Int(estimate.carbs.rounded())
        fat = Int(estimate.fat.rounded())
    }

    public init(_ total: PlateTotal) {
        confidence = .photo
        kcal = Self.nearestTen(total.kcal)
        kcalLow = Self.nearestTen(total.kcalRange.lowerBound)
        kcalHigh = Self.nearestTen(total.kcalRange.upperBound)
        protein = Int(total.protein.rounded())
        carbs = Int(total.carbs.rounded())
        fat = Int(total.fat.rounded())
    }

    /// 635 -> 640, 634 -> 630 (halves round up).
    private static func nearestTen(_ value: Double) -> Int {
        Int((value / 10).rounded()) * 10
    }
}
