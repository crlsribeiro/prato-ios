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
                .map { item in
                    MealRecord.Item(
                        foodID: FoodID(rawValue: item.foodID),
                        portion: Portion(rawValue: item.portionRaw) ?? .normal,
                        grams: item.grams
                    )
                },
            catalogVersion: catalogVersion,
            thumbnailJPEG: thumbnailJPEG
        )
    }
}
