import Foundation
import SwiftData

/// Slice 2: the meal also keeps its Apple Health sync state (H6). Only optional attributes
/// were added, so the migration from V1 is lightweight. V1 stays untouched for the plan.
enum SchemaV2: VersionedSchema {
    // Computed, not stored: `Schema.Version` is not `Sendable` in older SDKs (Xcode 16).
    static var versionIdentifier: Schema.Version {
        Schema.Version(2, 0, 0)
    }

    static var models: [any PersistentModel.Type] {
        [MealEntity.self, MealItemEntity.self]
    }

    /// A confirmed meal. Numbers are a snapshot (D7); the original photo is never stored (RN19).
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

    /// One food of a meal, identical to V1.
    @Model
    final class MealItemEntity {
        var position: Int
        var foodID: String
        var portionRaw: String
        var grams: Double
        var meal: MealEntity?

        init(position: Int, foodID: String, portionRaw: String, grams: Double) {
            self.position = position
            self.foodID = foodID
            self.portionRaw = portionRaw
            self.grams = grams
        }
    }
}

/// The app always works with the latest schema.
typealias MealEntity = SchemaV2.MealEntity
typealias MealItemEntity = SchemaV2.MealItemEntity

/// Migrations between schema versions.
enum PratoMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] {
        [SchemaV1.self, SchemaV2.self]
    }

    static var stages: [MigrationStage] {
        [.lightweight(fromVersion: SchemaV1.self, toVersion: SchemaV2.self)]
    }
}
