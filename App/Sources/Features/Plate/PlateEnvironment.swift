import Core
import Foundation

/// What the plate screen depends on. Tests pass fakes; the app passes the real services.
@MainActor
struct PlateEnvironment {
    var catalog: any FoodCatalog
    var repository: any MealRepository
    var speech: any SpeechSpeaking
    var audioContext: any AudioContextProviding
    /// The "Speak result" setting, read each time a result appears.
    var speakSetting: () -> Bool
    var makeID: () -> UUID = UUID.init
}
