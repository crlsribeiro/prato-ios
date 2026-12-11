import Core
import Foundation
import SwiftData
import Testing
@testable import Prato

/// A store written by slice 1a (schema 1.0.0) opens with schema 2.0.0 and keeps every meal (2a-05, B1).
@MainActor
@Suite("Schema migration V1 → V2", .serialized)
struct SchemaMigrationTests {
    @Test("A V1 meal with 2 items survives the migration and reads as skipped")
    func migratesV1Store() throws {
        let folder = FileManager.default.temporaryDirectory
            .appendingPathComponent("prato-migration-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        defer { try? FileManager.default.removeItem(at: folder) }
        let url = folder.appendingPathComponent("meals.store")
        let mealID = UUID()
        let takenAt = Date(timeIntervalSince1970: 1_797_090_420)

        try writeV1Meal(id: mealID, takenAt: takenAt, at: url)

        let container = try PersistenceController.makeContainer(url: url)
        let repository = SwiftDataMealRepository(context: container.mainContext)
        let interval = DateInterval(start: takenAt.addingTimeInterval(-60), duration: 120)
        let meal = try #require(try repository.meals(in: interval).first)
        #expect(meal.id == mealID)
        #expect(meal.kcal == 640)
        #expect(meal.items.map(\.foodID) == ["rice", "beans-carioca"])
        #expect(meal.thumbnailJPEG == Data([0xFF, 0xD8, 0xFF]))
        #expect(try repository.healthSync(for: mealID) == .skipped)
        let entity = try #require(try container.mainContext.fetch(FetchDescriptor<MealEntity>()).first)
        #expect(entity.healthSyncRaw == nil)
        #expect(entity.healthSyncChangedAt == nil)
    }

    @Test("The plan goes from 1.0.0 to 2.0.0 with one lightweight stage")
    func planShape() {
        #expect(PratoMigrationPlan.schemas.map { $0.versionIdentifier } == [
            Schema.Version(1, 0, 0), Schema.Version(2, 0, 0)
        ])
        #expect(PratoMigrationPlan.stages.count == 1)
        #expect(SchemaV2.models.count == 2)
    }

    /// Writes one meal exactly as slice 1a did, with schema V1 only.
    private func writeV1Meal(id: UUID, takenAt: Date, at url: URL) throws {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: configuration)
        let context = ModelContext(container)
        let meal = SchemaV1.MealEntity(
            id: id,
            takenAt: takenAt,
            confidenceRaw: "weighed",
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            catalogVersion: "TACO-4-2011+prato-1",
            thumbnailJPEG: Data([0xFF, 0xD8, 0xFF])
        )
        context.insert(meal)
        meal.items = [
            SchemaV1.MealItemEntity(position: 0, foodID: "rice", portionRaw: "normal", grams: 200),
            SchemaV1.MealItemEntity(position: 1, foodID: "beans-carioca", portionRaw: "normal", grams: 282)
        ]
        try context.save()
    }
}
