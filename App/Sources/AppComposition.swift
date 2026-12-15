import AVFoundation
import Core
import Foundation
import OSLog
import SwiftData
import UIKit

/// Builds the real services once for the whole app and hands them to the router.
@MainActor
struct AppComposition {
    let router: AppRouter
    let previewSession: AVCaptureSession
    let settings: SettingsInfo

    init(store: AppStore) {
        let catalog = Self.loadCatalog()
        let repository = SwiftDataMealRepository(context: store.container.mainContext)
        let voice = VoiceServices()
        let flags = FeatureFlags.current
        let plateCounters = PlateCounters(defaults: .standard)
        let cameraService = CameraService()
        previewSession = cameraService.sessionHolder.session
        settings = SettingsInfo(
            catalogVersion: catalog.version,
            skipWeightEnabled: flags.skipWeight,
            mealCounts: { try? repository.mealCounts() }
        )
        router = AppRouter(
            camera: CameraViewModel(camera: cameraService),
            today: TodayViewModel(
                repository: repository,
                health: Self.makeHealthCoordinator(
                    enabled: flags.healthKitSync,
                    ledger: repository,
                    defaults: .standard,
                    catalog: catalog
                ),
                storageIsTemporary: store.isTemporary,
                voiceOverRunning: { UIAccessibility.isVoiceOverRunning }
            ),
            makePlate: { photo in
                PlateViewModel(
                    photo: photo,
                    environment: PlateEnvironment(
                        catalog: catalog,
                        repository: repository,
                        speech: voice.speech,
                        audioContext: voice.audioContext,
                        speakSetting: { SpeechSettings.speakResult(in: .standard) },
                        skipWeightEnabled: flags.skipWeight,
                        addWeightUsed: { plateCounters.recordAddWeightUsed() }
                    )
                )
            }
        )
    }

    /// Apple Health only with the `healthKitSync` flag on (RN1). `nil` = exactly slice 1a.
    static func makeHealthCoordinator(
        enabled: Bool,
        ledger: any HealthSyncLedger,
        defaults: UserDefaults,
        catalog: some FoodCatalog
    ) -> HealthSyncCoordinator? {
        guard enabled else { return nil }
        return HealthSyncCoordinator(
            store: HealthKitStore(),
            ledger: ledger,
            preferences: HealthSyncPreferences(defaults: defaults),
            foodNames: { ids in foodNames(for: ids, catalog: catalog, bundle: .main) },
            now: Date.init
        )
    }

    /// Names as the chips show them, in the app language (RN8). Unknown foods are left out.
    static func foodNames(for ids: [FoodID], catalog: some FoodCatalog, bundle: Bundle) -> [String] {
        ids.compactMap { id in
            catalog.food(id).map { bundle.localizedString(forKey: $0.nameKey, value: nil, table: "Localizable") }
        }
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
