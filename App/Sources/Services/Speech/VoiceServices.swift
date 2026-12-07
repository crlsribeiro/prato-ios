import Foundation

/// The app voice and the audio context, wired together: unplugging the headphones stops the voice
/// before the sound jumps to the speaker. One instance for the whole app.
@MainActor
final class VoiceServices {
    let speech: SpeechService
    let audioContext: AudioContextProvider

    init(speech: SpeechService = SpeechService(), audioContext: AudioContextProvider = AudioContextProvider()) {
        self.speech = speech
        self.audioContext = audioContext
        audioContext.onHeadphonesUnplugged = { [weak speech] in speech?.stop() }
    }
}
