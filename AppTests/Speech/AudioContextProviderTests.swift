import AVFoundation
import Foundation
import Testing
@testable import Prato

/// What the device is doing, read before each result is spoken.
@MainActor
@Suite("Audio context provider")
struct AudioContextProviderTests {
    private final class Device {
        var outputs: [AVAudioSession.Port] = [.builtInSpeaker]
        var voiceOver = false
        var call = false
    }

    private let device = Device()
    private let center = NotificationCenter()

    private func makeProvider() -> AudioContextProvider {
        let device = device
        return AudioContextProvider(
            sources: .init(
                outputPorts: { device.outputs },
                voiceOverRunning: { device.voiceOver },
                inCall: { device.call }
            ),
            notificationCenter: center
        )
    }

    private func postRouteChange(_ reason: AVAudioSession.RouteChangeReason) {
        center.post(
            name: AVAudioSession.routeChangeNotification,
            object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: reason.rawValue]
        )
    }

    @Test("Reads the current route each time: AirPods connected means headphones")
    func readsRouteLive() {
        let provider = makeProvider()
        #expect(!provider.headphonesConnected)

        device.outputs = [.bluetoothA2DP]

        #expect(provider.headphonesConnected)
    }

    @Test("AirPlay is not headphones")
    func airPlayIsNotPrivate() {
        device.outputs = [.airPlay]

        #expect(!makeProvider().headphonesConnected)
    }

    @Test("Reads VoiceOver and calls")
    func readsVoiceOverAndCall() {
        let provider = makeProvider()
        device.voiceOver = true
        device.call = true

        #expect(provider.voiceOverRunning)
        #expect(provider.inCall)
    }

    @Test("Unplugging the headphones stops the voice before it reaches the speaker")
    func headphonesUnplugged() {
        let provider = makeProvider()
        var stops = 0
        provider.onHeadphonesUnplugged = { stops += 1 }

        postRouteChange(.oldDeviceUnavailable)

        #expect(stops == 1)
    }

    @Test("Plugging headphones in or other route changes do not stop the voice")
    func otherRouteChanges() {
        let provider = makeProvider()
        var stops = 0
        provider.onHeadphonesUnplugged = { stops += 1 }

        postRouteChange(.newDeviceAvailable)
        postRouteChange(.categoryChange)

        #expect(stops == 0)
    }
}
