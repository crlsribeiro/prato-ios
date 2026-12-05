/// Splits a weighed total between the foods on the plate.
///
/// Without photo recognition there is no real proportion, so each food weighs
/// `total × (typical portion × factor) / Σ(typical portion × factor)`.
public enum PortionSplitter {
    /// Grams per food. The values add up to `totalGrams`; a single food gets everything.
    /// Foods missing from the catalog are left out (the calculator reports them first).
    public static func split(totalGrams: Double, items: [PlateItem], catalog: some FoodCatalog) -> [FoodID: Double] {
        let weights = relativeWeights(items: items, catalog: catalog)
        let sum = weights.values.reduce(0, +)
        guard sum > 0 else { return [:] }
        return weights.mapValues { totalGrams * $0 / sum }
    }

    /// Weight guessed without a scale: the sum of typical portions times their factor.
    public static func estimatedTotal(items: [PlateItem], catalog: some FoodCatalog) -> Double {
        relativeWeights(items: items, catalog: catalog).values.reduce(0, +)
    }

    private static func relativeWeights(items: [PlateItem], catalog: some FoodCatalog) -> [FoodID: Double] {
        var weights: [FoodID: Double] = [:]
        for item in items {
            guard let food = catalog.food(item.foodID) else { continue }
            weights[item.foodID, default: 0] += food.typicalPortionGrams * item.portion.factor
        }
        return weights
    }
}
