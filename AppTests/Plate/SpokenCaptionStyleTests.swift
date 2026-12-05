import Core
import Testing
@testable import Prato

/// The caption icon tells what happened with the voice (design, "Legenda da fala").
@Suite("Spoken caption style")
struct SpokenCaptionStyleTests {
    @Test("While speaking, the wave animates and the current word is highlighted")
    func speaking() {
        let style = SpokenCaptionStyle(
            isSpeaking: true,
            hasUnheardResult: true,
            lastSpeechAction: .speak(.playEvenIfSilent)
        )

        #expect(style == .speaking)
        #expect(style.systemImage == "waveform")
        #expect(style.highlightsWords)
    }

    @Test("After an edit the caption shows the new numbers with a refresh icon")
    func updated() {
        let style = SpokenCaptionStyle(
            isSpeaking: false,
            hasUnheardResult: true,
            lastSpeechAction: .speak(.respectSilentSwitch)
        )

        #expect(style == .updated)
        #expect(style.systemImage == "arrow.clockwise")
    }

    @Test("When the app did not speak, the caption shows a muted speaker")
    func silent() {
        let style = SpokenCaptionStyle(isSpeaking: false, hasUnheardResult: false, lastSpeechAction: SpeechAction.none)

        #expect(style == .silent)
        #expect(style.systemImage == "speaker.slash")
        #expect(style.highlightsWords == false)
    }

    @Test("After speaking or a VoiceOver announcement, a still speaker", arguments: [
        SpeechAction.speak(.respectSilentSwitch), .speak(.playEvenIfSilent), .announceWithVoiceOver
    ])
    func spoken(action: SpeechAction) {
        let style = SpokenCaptionStyle(isSpeaking: false, hasUnheardResult: false, lastSpeechAction: action)

        #expect(style == .spoken)
        #expect(style.systemImage == "speaker.wave.2")
    }
}
