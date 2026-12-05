/// Margins shown around the calories. [PREMISSA] until the 50-plate reference set is measured.
public struct EstimateMargins: Equatable, Sendable {
    /// RN4: with the real weight.
    public var weighed: Double
    /// RN3: photo only, no weight.
    public var photo: Double

    public init(weighed: Double = 0.15, photo: Double = 0.30) {
        self.weighed = weighed
        self.photo = photo
    }
}

public enum CalculationError: Error, Equatable, Sendable {
    case noItems
    case unknownFood(FoodID)
}

/// Turns the chosen foods (and the weight, when there is one) into calories and macros.
public struct NutritionCalculator: Sendable {
    private let catalog: any FoodCatalog
    private let margins: EstimateMargins

    public init(catalog: some FoodCatalog, margins: EstimateMargins = .init()) {
        self.catalog = catalog
        self.margins = margins
    }

    /// With `weighedGrams`, the plate weighs exactly that (RN4). Without it, the weight
    /// comes from typical portions and the range is wider (RN3).
    public func estimate(items: [PlateItem], weighedGrams: Int?) throws(CalculationError) -> PlateEstimate {
        guard !items.isEmpty else { throw .noItems }
        if let missing = items.first(where: { catalog.food($0.foodID) == nil }) {
            throw .unknownFood(missing.foodID)
        }

        let confidence: Confidence = weighedGrams == nil ? .photo : .weighed
        let totalGrams = weighedGrams.map(Double.init) ?? PortionSplitter.estimatedTotal(items: items, catalog: catalog)
        let itemGrams = PortionSplitter.split(totalGrams: totalGrams, items: items, catalog: catalog)
        let totals = nutrients(for: itemGrams)
        let margin = confidence == .weighed ? margins.weighed : margins.photo

        return PlateEstimate(
            confidence: confidence,
            totalGrams: totalGrams,
            itemGrams: itemGrams,
            kcal: totals.kcal,
            kcalRange: totals.kcal * (1 - margin) ... totals.kcal * (1 + margin),
            protein: totals.protein,
            carbs: totals.carbs,
            fat: totals.fat,
            marginPercent: Int((margin * 100).rounded())
        )
    }

    private struct Totals {
        var kcal = 0.0
        var protein = 0.0
        var carbs = 0.0
        var fat = 0.0
    }

    private func nutrients(for itemGrams: [FoodID: Double]) -> Totals {
        var totals = Totals()
        for (id, grams) in itemGrams {
            guard let per100g = catalog.food(id)?.per100g else { continue }
            let share = grams / 100
            totals.kcal += per100g.kcal * share
            totals.protein += per100g.protein * share
            totals.carbs += per100g.carbs * share
            totals.fat += per100g.fat * share
        }
        return totals
    }
}
