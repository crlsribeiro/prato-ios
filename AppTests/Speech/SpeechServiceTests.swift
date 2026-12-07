import AVFoundation
import Core
import Foundation
import Testing
@testable import Prato

/// The real voice, with the synthesizer and the audio session replaced by recorders.
@MainActor
@Suite("Speech service")
struct SpeechServiceTests {
    private let synthesizer = FakeSynthesizer()
    private let session = FakeAudioSession()
    private let text = "Cerca de 590 calorias. 60 gramas de proteína, 71 de carboidrato e 5 de gordura."

    private func makeService(
        hasVoice: Bool = true,
        announced: @escaping @MainActor (String) -> Void = { _ in }
    ) -> SpeechService {
        SpeechService(
            synthesizer: synthesizer,
            session: session,
            hasVoice: { _ in hasVoice },
            announcementDelay: .zero,
            postAnnouncement: announced
        )
    }

    @Test("Without headphones it sets the ambient category, activates the session and speaks in Portuguese")
    func speaksRespectingSilentSwitch() throws {
        let service = makeService()

        service.speak(text, language: "pt-BR", policy: .respectSilentSwitch)

        #expect(session.calls == [.category(.ambient, .default, []), .activate])
        let utterance = try #require(synthesizer.utterances.first)
        #expect(utterance.speechString == text)
        #expect(synthesizer.usesApplicationAudioSession)
        #expect(service.isSpeaking)
    }

    @Test("Listen again or headphones use playback with spoken audio and ducking")
    func speaksEvenIfSilent() {
        let service = makeService()

        service.speak(text, language: "pt-BR", policy: .playEvenIfSilent)

        #expect(session.calls == [.category(.playback, .spokenAudio, [.duckOthers]), .activate])
        #expect(synthesizer.utterances.count == 1)
    }

    @Test("Without a voice for the language there is only the caption: no session, no sound, no error")
    func missingVoice() {
        let service = makeService(hasVoice: false)

        service.speak(text, language: "pt-BR", policy: .playEvenIfSilent)

        #expect(session.calls.isEmpty)
        #expect(synthesizer.utterances.isEmpty)
        #expect(!service.isSpeaking)
    }

    @Test("If the audio session cannot start, it does not speak")
    func sessionFails() {
        session.failsToActivate = true
        let service = makeService()

        service.speak(text, language: "pt-BR", policy: .respectSilentSwitch)

        #expect(synthesizer.utterances.isEmpty)
        #expect(!service.isSpeaking)
    }

    @Test("The caption follows the word being spoken")
    func spokenRange() throws {
        let service = makeService()
        service.speak(text, language: "pt-BR", policy: .respectSilentSwitch)
        let utterance = try #require(synthesizer.utterances.first)

        service.willSpeak(NSRange(location: 9, length: 3), of: ObjectIdentifier(utterance))

        let range = try #require(service.spokenRange)
        #expect(text[range] == "590")
    }

    @Test("When the voice finishes, the session is released and other apps are told to resume")
    func finishReleasesSession() throws {
        let service = makeService()
        service.speak(text, language: "pt-BR", policy: .playEvenIfSilent)
        let utterance = try #require(synthesizer.utterances.first)

        service.didEnd(ObjectIdentifier(utterance))

        #expect(!service.isSpeaking)
        #expect(service.spokenRange == nil)
        #expect(session.calls.last == .deactivate(notifyingOthers: true))
    }

    @Test("Stop silences the voice right away")
    func stop() throws {
        let service = makeService()
        service.speak(text, language: "pt-BR", policy: .respectSilentSwitch)

        service.stop()

        #expect(synthesizer.stopCalls == 1)
        #expect(!service.isSpeaking)
        #expect(service.spokenRange == nil)
    }

    @Test("Stop when nothing is speaking does nothing")
    func stopWhenIdle() {
        let service = makeService()

        service.stop()

        #expect(synthesizer.stopCalls == 0)
        #expect(session.calls.isEmpty)
    }

    @Test("The end of an old sentence does not cut the new one")
    func staleEndIsIgnored() throws {
        let service = makeService()
        service.speak("old", language: "pt-BR", policy: .respectSilentSwitch)
        let old = try #require(synthesizer.utterances.first)
        service.speak(text, language: "pt-BR", policy: .playEvenIfSilent)

        service.didEnd(ObjectIdentifier(old))

        #expect(service.isSpeaking)
        #expect(!session.calls.contains(.deactivate(notifyingOthers: true)))
    }

    @Test("VoiceOver gets an announcement and never the app voice (RN10)", .tags(.acceptance))
    func announceUsesVoiceOver() async {
        var announcements: [String] = []
        let service = makeService { announcements.append($0) }

        service.announce(text)
        await service.pendingAnnouncement?.value

        #expect(announcements == [text])
        #expect(synthesizer.utterances.isEmpty)
        #expect(session.calls.isEmpty)
    }

    @Test("Leaving the screen before the announcement cancels it")
    func stopCancelsAnnouncement() async {
        var announcements: [String] = []
        let service = SpeechService(
            synthesizer: synthesizer,
            session: session,
            hasVoice: { _ in true },
            announcementDelay: .seconds(60),
            postAnnouncement: { announcements.append($0) }
        )

        service.announce(text)
        let pending = service.pendingAnnouncement
        service.stop()
        await pending?.value

        #expect(announcements.isEmpty)
    }
}
