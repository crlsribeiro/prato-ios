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
    /// `nil` with the `login` flag off (RN16).
    let account: AccountSession?
    /// `nil` with the `dailyGoal` flag off (RN40).
    let goal: GoalBook?
    /// Names of the foods in the app language, for the meals of the home.
    let foodNames: ([FoodID]) -> [String]

    init(store: AppStore, flags: FeatureFlags = .current, goalStore: GoalFileStore = GoalFileStore()) {
        let catalog = Self.loadCatalog()
        let repository = SwiftDataMealRepository(context: store.container.mainContext)
        let plateCounters = PlateCounters(defaults: .standard)
        let health = Self.makeHealthCoordinator(
            enabled: flags.healthKitSync, ledger: repository, defaults: .standard, catalog: catalog
        )
        foodNames = { Self.foodNames(for: $0, catalog: catalog, bundle: .main) }
        account = Self.makeAccountSession(enabled: flags.login, defaults: .standard)
        goal = Self.makeGoalBook(enabled: flags.dailyGoal, store: goalStore)
        let cameraService = CameraService()
        previewSession = cameraService.sessionHolder.session
        settings = SettingsInfo(
            catalogVersion: catalog.version,
            skipWeightEnabled: flags.skipWeight,
            mealCounts: { try? repository.mealCounts() },
            addWeightUsed: { plateCounters.addWeightUsed },
            account: account,
            goal: goal,
            goalCounters: goal.map { _ in GoalCounters(defaults: .standard) },
            homeCounters: flags.home ? HomeCounters(defaults: .standard) : nil,
            deletionSupport: Self.makeDeletionSupport(goal: goal, file: goalStore, defaults: .standard)
        )
        let plateEnvironment = Self.makePlateEnvironment(
            catalog: catalog, repository: repository, counters: plateCounters, flags: flags, account: account
        )
        router = AppRouter(
            camera: CameraViewModel(camera: cameraService),
            today: Self.makeToday(repository: repository, health: health, store: store, followsTimeZone: flags.home),
            account: account,
            goal: goal,
            goalCounters: settings.goalCounters,
            homeCounters: settings.homeCounters,
            makePlate: { photo in PlateViewModel(photo: photo, environment: plateEnvironment) }
        )
    }

    private static func makePlateEnvironment(
        catalog: BundledFoodCatalog,
        repository: any MealRepository,
        counters: PlateCounters,
        flags: FeatureFlags,
        account: AccountSession?
    ) -> PlateEnvironment {
        let voice = VoiceServices()
        return PlateEnvironment(
            catalog: catalog,
            repository: repository,
            speech: voice.speech,
            audioContext: voice.audioContext,
            speakSetting: { SpeechSettings.speakResult(in: .standard) },
            skipWeightEnabled: flags.skipWeight,
            addWeightUsed: { counters.recordAddWeightUsed() },
            weightHabit: WeightHabitNoteStore(defaults: .standard),
            takeNameForAutomaticSpeech: { account?.takeNameForAutomaticSpeech() }
        )
    }

    private static func makeToday(
        repository: any MealRepository,
        health: HealthSyncCoordinator?,
        store: AppStore,
        followsTimeZone: Bool
    ) -> TodayViewModel {
        // Without the home, the time zone of the launch, as before.
        let calendar = followsTimeZone ? Calendar.autoupdatingCurrent : .current
        return TodayViewModel(
            repository: repository,
            health: health,
            storageIsTemporary: store.isTemporary,
            calendar: { calendar },
            voiceOverRunning: { UIAccessibility.isVoiceOverRunning }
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

    /// The account only with the `login` flag on (RN16). `nil` = the app without login: nothing reads the
    /// Keychain, Settings has no account section and the speech has no name.
    static func makeAccountSession(enabled: Bool, defaults: UserDefaults) -> AccountSession? {
        guard enabled else { return nil }
        return AccountSession(
            authorizer: AppleIDAuthorizer(),
            store: KeychainAccountStore(),
            connectivity: NetworkConnectivity(),
            preferences: AccountPreferences(defaults: defaults)
        )
    }

    /// The answers only with the `dailyGoal` flag on (RN40). `nil` = nothing reads or creates the file.
    static func makeGoalBook(enabled: Bool, store: GoalFileStore) -> GoalBook? {
        enabled ? GoalBook(store: store) : nil
    }

    /// Without a book, only who answered before the flag was turned off notices anything.
    static func makeDeletionSupport(
        goal: GoalBook?,
        file: GoalFileStore,
        defaults: UserDefaults
    ) -> AccountDeletionSupport {
        AccountDeletionSupport(
            answers: StoredAnswers(book: goal, file: file),
            marker: DeletionMarker(defaults: defaults),
            alwaysMarks: goal != nil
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
