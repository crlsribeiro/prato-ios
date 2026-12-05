import SwiftData
import SwiftUI

@main
struct PratoApp: App {
    private let modelContainer = PersistenceController.makeAppContainer()

    var body: some Scene {
        WindowGroup {
            RootView(environment: .current)
        }
        .modelContainer(modelContainer)
    }
}
