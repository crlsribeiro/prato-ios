import Foundation
import OSLog
import SwiftData

/// Builds the SwiftData container: local store only, never iCloud (health data stays on the iPhone).
enum PersistenceController {
    private static let logger = Logger(subsystem: "app.prato", category: "persistence")

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: SchemaV1.self)
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, migrationPlan: PratoMigrationPlan.self, configurations: configuration)
    }

    /// Container for the app. If the store on disk cannot open, the app still starts with
    /// an in-memory store (nothing is saved) instead of crashing at launch.
    static func makeAppContainer() -> ModelContainer {
        do {
            // On first launch the folder does not exist yet and Core Data logs scary (harmless) errors.
            try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
            return try makeContainer()
        } catch {
            logger.error("Could not open the meal store: \(error.localizedDescription, privacy: .public)")
        }
        do {
            return try makeContainer(inMemory: true)
        } catch {
            fatalError("Could not create even an in-memory meal store: \(error)")
        }
    }
}
