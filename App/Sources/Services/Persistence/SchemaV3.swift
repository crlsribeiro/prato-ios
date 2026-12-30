import Foundation
import SwiftData

/// Só a foto: each food also keeps its name, its values and where they came from, because it may not be in
/// any table. Only optional attributes were added, so the migration from V2 is lightweight and old meals,
/// with or without weight, stay as they are.
enum SchemaV3: VersionedSchema {
    // Computed, not stored: `Schema.Version` is not `Sendable` in older SDKs (Xcode 16).
    static var versionIdentifier: Schema.Version {
        Schema.Version(3, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        [MealEntity.self, MealItemEntity.self]
    }

    /// A confirmed meal, identical to V2.
    @Model
    final class MealEntity {
        #Index<MealEntity>([\.takenAt])

        @Attribute(.unique) var id: UUID
        var takenAt: Date
        var confidenceRaw: String
        var weighedGrams: Int?
        var kcal: Double
        var kcalLow: Double
        var kcalHigh: Double
        var protein: Double
        var carbs: Double
        var fat: Double
        var catalogVersion: String
        @Attribute(.externalStorage) var thumbnailJPEG: Data?
        @Relationship(deleteRule: .cascade, inverse: \MealItemEntity.meal)
        var items: [MealItemEntity] = []
        /// `HealthSyncState.rawValue`. `nil` = meal from before slice 2, read as skipped.
        var healthSyncRaw: String?
        /// When the state last changed: became pending (confirm) or synced/skipped.
        var healthSyncChangedAt: Date?

        init(
            id: UUID,
            takenAt: Date,
            confidenceRaw: String,
            weighedGrams: Int?,
            kcal: Double,
            kcalLow: Double,
            kcalHigh: Double,
            protein: Double,
            carbs: Double,
            fat: Double,
            catalogVersion: String,
            thumbnailJPEG: Data?
        ) {
            self.id = id
            self.takenAt = takenAt
            self.confidenceRaw = confidenceRaw
            self.weighedGrams = weighedGrams
            self.kcal = kcal
            self.kcalLow = kcalLow
            self.kcalHigh = kcalHigh
            self.protein = protein
            self.carbs = carbs
            self.fat = fat
            self.catalogVersion = catalogVersion
            self.thumbnailJPEG = thumbnailJPEG
        }
    }

    /// One food of a meal. The new values are `nil` in meals chosen from the list.
    @Model
    final class MealItemEntity {
        var position: Int
        var foodID: String
        var portionRaw: String
        var grams: Double
        var meal: MealEntity?
        /// Name shown when the meal was confirmed.
        var name: String?
        var kcalPer100g: Double?
        var proteinPer100g: Double?
        var carbsPer100g: Double?
        var fatPer100g: Double?
        /// `FoodSource.rawValue`.
        var sourceRaw: String?

        init(position: Int, foodID: String, portionRaw: String, grams: Double) {
            self.position = position
            self.foodID = foodID
            self.portionRaw = portionRaw
            self.grams = grams
        }
    }
}

/// The app always works with the latest schema.
typealias MealEntity = SchemaV3.MealEntity
typealias MealItemEntity = SchemaV3.MealItemEntity

/// Migrations between schema versions.
enum PratoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self, SchemaV3.self]
    }

    static var stages: [MigrationStage] {
        [
            .lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self),
            .lightweight(fromVersion: SchemaV2.self, toVersion: SchemaV3.self)
        ]
    }
}
