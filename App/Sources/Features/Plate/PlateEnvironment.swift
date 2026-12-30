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
    /// The `skipWeight` flag (RN2), read once by `AppComposition`. Off = exactly slice 1a.
    var skipWeightEnabled = false
    /// 3b: "Add weight" closed a range into a real weight (Diagnostics counter).
    var addWeightUsed: () -> Void = {}
    /// 3c: remembers the habit note; `nil` = no habit (tests and previews that do not need it).
    var weightHabit: WeightHabitNoteStore?
    /// Login (RN6): marks today's first automatic speech and returns the name only for it.
    /// `nil` name = speech as without an account.
    var takeNameForAutomaticSpeech: () -> String? = { nil }
}

extension PlateEnvironment {
    func speechAction(for trigger: SpeechTrigger) -> SpeechAction {
        let context = SpeechContext(
            speakSetting: speakSetting(),
            voiceOverRunning: audioContext.voiceOverRunning,
            headphonesConnected: audioContext.headphonesConnected,
            inCall: audioContext.inCall
        )
        return SpeechPolicy.action(for: trigger, in: context)
    }

    func say(_ text: String, _ action: SpeechAction) {
        switch action {
        case .none:
            break
        case .announceWithVoiceOver:
            speech.announce(text)
        case let .speak(policy):
            speech.speak(text, language: SpokenText.language, policy: policy)
        }
    }
}
