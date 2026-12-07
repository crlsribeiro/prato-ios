import Accessibility
import AVFoundation
import Core
import Observation
import OSLog

/// The app voice: `AVSpeechSynthesizer` with the audio session set for each sentence (D8),
/// or a VoiceOver announcement instead of the voice when VoiceOver is on (D9, RN10).
@MainActor
@Observable
final class SpeechService: NSObject, SpeechSpeaking {
    private(set) var isSpeaking = false
    private(set) var spokenRange: Range<String.Index>?

    /// The VoiceOver announcement waiting for the screen change to settle. Exposed for tests.
    @ObservationIgnored private(set) var pendingAnnouncement: Task<Void, Never>?

    @ObservationIgnored private let synthesizer: any SpeechSynthesizing
    @ObservationIgnored private let session: any AudioSessionControlling
    @ObservationIgnored private let hasVoice: (String) -> Bool
    @ObservationIgnored private let announcementDelay: Duration
    @ObservationIgnored private let postAnnouncement: @MainActor (String) -> Void
    /// The sentence being spoken. Kept alive so its identity is never reused.
    @ObservationIgnored private var currentUtterance: AVSpeechUtterance?
    @ObservationIgnored private let logger = Logger(subsystem: "app.prato", category: "speech")

    init(
        synthesizer: any SpeechSynthesizing = AVSpeechSynthesizer(),
        session: any AudioSessionControlling = AVAudioSession.sharedInstance(),
        hasVoice: @escaping (String) -> Bool = { AVSpeechSynthesisVoice(language: $0) != nil },
        announcementDelay: Duration = .milliseconds(500),
        postAnnouncement: @escaping @MainActor (String) -> Void = SpeechService.postVoiceOverAnnouncement
    ) {
        self.synthesizer = synthesizer
        self.session = session
        self.hasVoice = hasVoice
        self.announcementDelay = announcementDelay
        self.postAnnouncement = postAnnouncement
        super.init()
        synthesizer.delegate = self
        synthesizer.usesApplicationAudioSession = true
    }

    func speak(_ text: String, language: String, policy: AudioPolicy) {
        stop()
        // No voice for the language: the caption is enough, without an error.
        guard hasVoice(language) else {
            logger.info("No voice for \(language, privacy: .public); showing the caption only")
            return
        }
        let setup = AudioSessionSetup(policy: policy)
        do {
            try session.setCategory(setup.category, mode: setup.mode, options: setup.options)
            try session.setActive(true, options: [])
        } catch {
            logger.error("Audio session failed: \(error.localizedDescription, privacy: .public)")
            return
        }
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: language)
        currentUtterance = utterance
        spokenRange = nil
        isSpeaking = true
        synthesizer.speak(utterance)
    }

    /// Half a second after the result appears, so it does not compete with the screen change.
    func announce(_ text: String) {
        stop()
        let delay = announcementDelay
        pendingAnnouncement = Task { [weak self] in
            try? await Task.sleep(for: delay)
            guard !Task.isCancelled else { return }
            self?.postAnnouncement(text)
        }
    }

    func stop() {
        pendingAnnouncement?.cancel()
        pendingAnnouncement = nil
        guard isSpeaking else { return }
        synthesizer.stopSpeaking(at: .immediate)
        // The session is released when the synthesizer confirms the cancel (`didEnd`).
        isSpeaking = false
        spokenRange = nil
    }

    // MARK: Synthesizer events (main actor)

    func willSpeak(_ range: NSRange, of utteranceID: ObjectIdentifier) {
        guard isSpeaking, let utterance = currentUtterance, ObjectIdentifier(utterance) == utteranceID else { return }
        spokenRange = Range(range, in: utterance.speechString)
    }

    /// Finished or cancelled. An old sentence ending late never cuts the new one.
    func didEnd(_ utteranceID: ObjectIdentifier) {
        guard let utterance = currentUtterance, ObjectIdentifier(utterance) == utteranceID else { return }
        currentUtterance = nil
        isSpeaking = false
        spokenRange = nil
        do {
            try session.setActive(false, options: .notifyOthersOnDeactivation)
        } catch {
            logger.error("Could not release the audio session: \(error.localizedDescription, privacy: .public)")
        }
    }

    static func postVoiceOverAnnouncement(_ text: String) {
        var message = AttributedString(text)
        message.accessibilitySpeechAnnouncementPriority = .high
        AccessibilityNotification.Announcement(message).post()
    }
}

extension SpeechService: AVSpeechSynthesizerDelegate {
    nonisolated func speechSynthesizer(
        _ synthesizer: AVSpeechSynthesizer,
        willSpeakRangeOfSpeechString characterRange: NSRange,
        utterance: AVSpeechUtterance
    ) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.willSpeak(characterRange, of: utteranceID) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.didEnd(utteranceID) }
    }

    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        let utteranceID = ObjectIdentifier(utterance)
        Task { @MainActor [weak self] in self?.didEnd(utteranceID) }
    }
}
