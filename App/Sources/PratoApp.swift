import OSLog
import SwiftData
import SwiftUI
import TipKit

@main
struct PratoApp: App {
    private let store: AppStore
    private let composition: AppComposition

    init() {
        store = PersistenceController.makeAppStore()
        composition = AppComposition(store: store)
        do {
            try Tips.configure()
        } catch {
            Logger(subsystem: "app.prato", category: "tips")
                .error("Tips are off: \(error.localizedDescription, privacy: .public)")
        }
    }

    var body: some Scene {
        WindowGroup {
            RootView(environment: .current, composition: composition)
        }
        .modelContainer(store.container)
    }
}
