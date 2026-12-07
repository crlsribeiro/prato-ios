#if DEBUG
import Core
import Foundation

/// Voice for SwiftUI previews: never talks, so the plate screen shows the caption only.
@MainActor
final class SilentSpeechService: SpeechSpeaking {
    let isSpeaking = false
    let spokenRange: Range<String.Index>? = nil

    func speak(_ text: String, language: String, policy: AudioPolicy) {}

    func announce(_ text: String) {}

    func stop() {}
}

/// Audio context for SwiftUI previews: no headphones, no VoiceOver, no call.
@MainActor
final class StaticAudioContext: AudioContextProviding {
    let headphonesConnected = false
    let voiceOverRunning = false
    let inCall = false
}
#endif
