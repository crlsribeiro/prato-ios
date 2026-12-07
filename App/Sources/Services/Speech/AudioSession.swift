import AVFoundation
import Core

/// The audio session as the speech service sees it. `AVAudioSession` in the app, a recorder in tests.
protocol AudioSessionControlling: AnyObject {
    func setCategory(
        _ category: AVAudioSession.Category,
        mode: AVAudioSession.Mode,
        options: AVAudioSession.CategoryOptions
    ) throws
    func setActive(_ active: Bool, options: AVAudioSession.SetActiveOptions) throws
}

extension AVAudioSession: AudioSessionControlling {}

/// The synthesizer as the speech service sees it. `AVSpeechSynthesizer` in the app, a recorder in tests.
protocol SpeechSynthesizing: AnyObject {
    var delegate: (any AVSpeechSynthesizerDelegate)? { get set }
    var usesApplicationAudioSession: Bool { get set }
    func speak(_ utterance: AVSpeechUtterance)
    @discardableResult
    func stopSpeaking(at boundary: AVSpeechBoundary) -> Bool
}

extension AVSpeechSynthesizer: SpeechSynthesizing {}

/// Audio category for each policy (D8). There is no public API to read the silent switch,
/// so the category decides: `.ambient` goes quiet with the switch on, `.playback` does not.
struct AudioSessionSetup: Equatable {
    let category: AVAudioSession.Category
    let mode: AVAudioSession.Mode
    let options: AVAudioSession.CategoryOptions

    init(policy: AudioPolicy) {
        switch policy {
        case .respectSilentSwitch:
            // Mixes with whatever is playing and respects the silent switch.
            category = .ambient
            mode = .default
            options = []
        case .playEvenIfSilent:
            // Headphones or an explicit "Listen again": lowers other audio while talking.
            category = .playback
            mode = .spokenAudio
            options = [.duckOthers]
        }
    }
}

/// Rules about where the sound goes.
enum AudioRoute {
    /// Outputs only the user hears. AirPlay is left out: it may be a speaker in the living room.
    static let privateOutputs: Set<AVAudioSession.Port> = [
        .headphones, .bluetoothA2DP, .bluetoothLE, .bluetoothHFP, .usbAudio, .carAudio
    ]

    static func isPrivate(outputs: [AVAudioSession.Port]) -> Bool {
        outputs.contains(where: privateOutputs.contains)
    }

    /// The device that was playing went away (headphones unplugged): stop before the speaker takes over.
    static func stopsSpeaking(after reason: AVAudioSession.RouteChangeReason?) -> Bool {
        reason == .oldDeviceUnavailable
    }
}
