import OSLog
import SwiftData
import SwiftUI
import TipKit

@main
struct PratoApp: App {
    private let modelContainer = PersistenceController.makeAppContainer()

    init() {
        do {
            try Tips.configure()
        } catch {
            Logger(subsystem: "app.prato", category: "tips")
                .error("Tips are off: \(error.localizedDescription, privacy: .public)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(environment: .current)
        }
        .modelContainer(modelContainer)
    }
}
