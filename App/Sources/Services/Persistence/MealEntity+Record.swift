import Core
import Foundation

extension MealEntity {
    /// New entity with the numbers of `record`. Items are attached by `replaceItems(with:)`.
    convenience init(_ record: MealRecord) {
        self.init(
            id: record.id,
            takenAt: record.takenAt,
            confidenceRaw: record.confidence.rawValue,
            weighedGrams: record.weighedGrams,
            kcal: record.kcal,
            kcalLow: record.kcalLow,
            kcalHigh: record.kcalHigh,
            protein: record.protein,
            carbs: record.carbs,
            fat: record.fat,
            catalogVersion: record.catalogVersion,
            thumbnailJPEG: record.thumbnailJPEG
        )
    }

    /// Copies every value of `record` except the id and the items.
    func update(from record: MealRecord) {
        takenAt = record.takenAt
        confidenceRaw = record.confidence.rawValue
        weighedGrams = record.weighedGrams
        kcal = record.kcal
        kcalLow = record.kcalLow
        kcalHigh = record.kcalHigh
        protein = record.protein
        carbs = record.carbs
        fat = record.fat
        catalogVersion = record.catalogVersion
        thumbnailJPEG = record.thumbnailJPEG
    }

    /// Domain value of this entity. Unknown stored values fall back to the safest reading:
    /// confidence `.photo` (shown as an estimate) and portion `.normal`.
    var record: MealRecord {
        MealRecord(
            id: id,
            takenAt: takenAt,
            confidence: Confidence(rawValue: confidenceRaw) ?? .photo,
            weighedGrams: weighedGrams,
            kcal: kcal,
            kcalLow: kcalLow,
            kcalHigh: kcalHigh,
            protein: protein,
            carbs: carbs,
            fat: fat,
            items: items
                .sorted { $0.position < $1.position }
                .map(\.record),
            catalogVersion: catalogVersion,
            thumbnailJPEG: thumbnailJPEG
        )
    }
}

extension MealItemEntity {
    convenience init(_ item: MealRecord.Item, position: Int) {
        self.init(
            position: position,
            foodID: item.foodID.rawValue,
            portionRaw: item.portion.rawValue,
            grams: item.grams
        )
        name = item.name
        kcalPer100g = item.per100g?.kcal
        proteinPer100g = item.per100g?.protein
        carbsPer100g = item.per100g?.carbs
        fatPer100g = item.per100g?.fat
        sourceRaw = item.source?.rawValue
    }

    var record: MealRecord.Item {
        MealRecord.Item(
            foodID: FoodID(rawValue: foodID),
            portion: Portion(rawValue: portionRaw) ?? .normal,
            grams: grams,
            name: name,
            per100g: per100g,
            source: sourceRaw.flatMap(FoodSource.init)
        )
    }

    /// The four values are saved together, so one missing means there are none.
    private var per100g: NutrientsPer100g? {
        guard let kcalPer100g, let proteinPer100g, let carbsPer100g, let fatPer100g else { return nil }
        return NutrientsPer100g(kcal: kcalPer100g, protein: proteinPer100g, carbs: carbsPer100g, fat: fatPer100g)
    }
}
