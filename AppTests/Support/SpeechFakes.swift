import AVFoundation
@testable import Prato

/// Records what was sent to the synthesizer, without making any sound.
final class FakeSynthesizer: SpeechSynthesizing {
    weak var delegate: (any AVSpeechSynthesizerDelegate)?
    var usesApplicationAudioSession = false
    private(set) var utterances: [AVSpeechUtterance] = []
    private(set) var stopCalls = 0

    func speak(_ utterance: AVSpeechUtterance) {
        utterances.append(utterance)
    }

    @discardableResult
    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool {
        stopCalls += 1
        return true
    }
}

/// Records the audio session changes, in order.
final class FakeAudioSession: AudioSessionControlling {
    enum Call: Equatable {
        case category(AVAudioSession.Category, AVAudioSession.Mode, AVAudioSession.CategoryOptions)
        case activate
        case deactivate(notifyingOthers: Bool)
    }

    var failsToActivate = false
    private(set) var calls: [Call] = []

    func setCategory(
        _ category: AVAudioSession.Category,
        mode: AVAudioSession.Mode,
        options: AVAudioSession.CategoryOptions
    ) throws {
        calls.append(.category(category, mode, options))
    }

    func setActive(_ active: Bool, options: AVAudioSession.SetActiveOptions) throws {
        if active {
            if failsToActivate { throw CocoaError(.featureUnsupported) }
            calls.append(.activate)
        } else {
            calls.append(.deactivate(notifyingOthers: options.contains(.notifyOthersOnDeactivation)))
        }
    }
}
