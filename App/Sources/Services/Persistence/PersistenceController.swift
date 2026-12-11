import Foundation
import OSLog
import SwiftData

/// Builds the SwiftData container: local store only, never iCloud (health data stays on the iPhone).
enum PersistenceController {
    private static let logger = Logger(subsystem: "app.prato", category: "persistence")

    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let configuration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: inMemory,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, migrationPlan: PratoMigrationPlan.self, configurations: configuration)
    }

    /// Store at a given file, migrated to the latest schema. Used by the migration tests.
    static func makeContainer(url: URL) throws -> ModelContainer {
        let configuration = ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, migrationPlan: PratoMigrationPlan.self, configurations: configuration)
    }

    private static var schema: Schema {
        Schema(versionedSchema: SchemaV2.self)
    }

    /// Container for the app. If the store on disk cannot open, the app still starts with
    /// an in-memory store (nothing is kept after closing) and says so with `isTemporary`,
    /// so the day list can warn instead of hiding it.
    static func makeAppStore(
        openOnDisk: () throws -> ModelContainer = PersistenceController.openOnDisk
    ) -> AppStore {
        do {
            return AppStore(container: try openOnDisk(), isTemporary: false)
        } catch {
            logger.error("Could not open the meal store: \(error.localizedDescription, privacy: .public)")
        }
        do {
            return AppStore(container: try makeContainer(inMemory: true), isTemporary: true)
        } catch {
            fatalError("Could not create even an in-memory meal store: \(error)")
        }
    }

    private static func openOnDisk() throws -> ModelContainer {
        // On first launch the folder does not exist yet and Core Data logs scary (harmless) errors.
        try FileManager.default.createDirectory(at: .applicationSupportDirectory, withIntermediateDirectories: true)
        return try makeContainer()
    }
}

/// The meal store the app runs with.
struct AppStore {
    let container: ModelContainer
    /// `true` when the disk store failed and the app is using memory only.
    let isTemporary: Bool
}
