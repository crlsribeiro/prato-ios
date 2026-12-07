import Core
import Foundation

/// The voice of the app: `SpeechService` (`AVSpeechSynthesizer`) in the app, fakes in tests and previews.
@MainActor
protocol SpeechSpeaking: AnyObject {
    var isSpeaking: Bool { get }
    /// The word being spoken, for the caption highlight.
    var spokenRange: Range<String.Index>? { get }
    func speak(_ text: String, language: String, policy: AudioPolicy)
    /// VoiceOver announcement, never the app voice on top of it (RN10).
    func announce(_ text: String)
    func stop()
}

/// What the device is doing right now (audio route, VoiceOver, calls).
@MainActor
protocol AudioContextProviding: AnyObject {
    var headphonesConnected: Bool { get }
    var voiceOverRunning: Bool { get }
    var inCall: Bool { get }
}
