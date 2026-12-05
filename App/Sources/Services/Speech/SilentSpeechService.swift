import Core
import Foundation

/// Stand-in voice until the real `SpeechService` (task 1a-12): it never talks,
/// so the plate screen shows the caption only. Used by previews and the temporary wiring.
@MainActor
final class SilentSpeechService: SpeechSpeaking {
    let isSpeaking = false
    let spokenRange: Range<String.Index>? = nil

    func speak(_ text: String, language: String, policy: AudioPolicy) {}

    func announce(_ text: String) {}

    func stop() {}
}

/// Stand-in audio context until `AudioContextProvider` (task 1a-12): no headphones, no VoiceOver, no call.
@MainActor
final class StaticAudioContext: AudioContextProviding {
    let headphonesConnected = false
    let voiceOverRunning = false
    let inCall = false
}
