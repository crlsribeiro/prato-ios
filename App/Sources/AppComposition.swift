import AVFoundation
import Core
import Foundation
import OSLog
import SwiftData

/// Builds the real services once for the whole app and hands them to the router.
@MainActor
struct AppComposition {
    let router: AppRouter
    let previewSession: AVCaptureSession
    let catalogVersion: String

    init(store: AppStore) {
        let catalog = Self.loadCatalog()
        let repository = SwiftDataMealRepository(context: store.container.mainContext)
        let voice = VoiceServices()
        let cameraService = CameraService()
        previewSession = cameraService.sessionHolder.session
        catalogVersion = catalog.version
        router = AppRouter(
            camera: CameraViewModel(camera: cameraService),
            today: TodayViewModel(repository: repository, storageIsTemporary: store.isTemporary),
            makePlate: { photo in
                PlateViewModel(
                    photo: photo,
                    environment: PlateEnvironment(
                        catalog: catalog,
                        repository: repository,
                        speech: voice.speech,
                        audioContext: voice.audioContext,
                        speakSetting: { SpeechSettings.speakResult(in: .standard) }
                    )
                )
            }
        )
    }

    /// The catalog ships in the app bundle; if it cannot load, chips are empty instead of a crash.
    private static func loadCatalog() -> BundledFoodCatalog {
        do {
            return try BundledFoodCatalog.load()
        } catch {
            Logger(subsystem: "app.prato", category: "catalog")
                .fault("Food catalog did not load: \(error.localizedDescription, privacy: .public)")
            return BundledFoodCatalog(source: "", version: "", foods: [])
        }
    }
}
