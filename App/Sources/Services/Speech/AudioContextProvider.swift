import AVFoundation
import CallKit
import UIKit

/// Reads the audio route, VoiceOver and calls each time a result is about to be spoken,
/// and reports when the headphones are unplugged so the voice stops before reaching the speaker.
@MainActor
final class AudioContextProvider: AudioContextProviding {
    struct Sources {
        var outputPorts: @MainActor () -> [AVAudioSession.Port]
        var voiceOverRunning: @MainActor () -> Bool
        var inCall: @MainActor () -> Bool
    }

    /// Called when the device that was playing goes away (headphones unplugged).
    var onHeadphonesUnplugged: (() -> Void)?

    private let sources: Sources
    private var routeObservation: NotificationObservation?

    init(sources: Sources = .live(), notificationCenter: NotificationCenter = .default) {
        self.sources = sources
        let token = notificationCenter.addObserver(
            forName: AVAudioSession.routeChangeNotification,
            object: nil,
            queue: .main
        ) { [weak self] notification in
            let rawReason = notification.userInfo?[AVAudioSessionRouteChangeReasonKey] as? UInt
            MainActor.assumeIsolated {
                self?.routeChanged(reason: rawReason.flatMap(AVAudioSession.RouteChangeReason.init(rawValue:)))
            }
        }
        routeObservation = NotificationObservation(center: notificationCenter, token: token)
    }

    var headphonesConnected: Bool {
        AudioRoute.isPrivate(outputs: sources.outputPorts())
    }

    var voiceOverRunning: Bool {
        sources.voiceOverRunning()
    }

    var inCall: Bool {
        sources.inCall()
    }

    private func routeChanged(reason: AVAudioSession.RouteChangeReason?) {
        guard AudioRoute.stopsSpeaking(after: reason) else { return }
        onHeadphonesUnplugged?()
    }
}

extension AudioContextProvider.Sources {
    /// The real device: current route, VoiceOver and CallKit (no permission needed).
    static func live() -> Self {
        let callObserver = CXCallObserver()
        return Self(
            outputPorts: { AVAudioSession.sharedInstance().currentRoute.outputs.map(\.portType) },
            voiceOverRunning: { UIAccessibility.isVoiceOverRunning },
            inCall: { callObserver.calls.contains { !$0.hasEnded } }
        )
    }
}

/// Removes a block-based observer when released.
private final class NotificationObservation {
    private let center: NotificationCenter
    private let token: any NSObjectProtocol

    init(center: NotificationCenter, token: any NSObjectProtocol) {
        self.center = center
        self.token = token
    }

    deinit {
        center.removeObserver(token)
    }
}
