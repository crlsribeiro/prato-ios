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

/// The voice and the route wired together, as the app builds them.
@MainActor
@Suite("Voice services")
struct VoiceServicesTests {
    @Test("Unplugging the headphones while talking stops the voice")
    func unplugStopsVoice() {
        let synthesizer = FakeSynthesizer()
        let center = NotificationCenter()
        let services = VoiceServices(
            speech: SpeechService(synthesizer: synthesizer, session: FakeAudioSession(), hasVoice: { _ in true }),
            audioContext: AudioContextProvider(
                sources: .init(outputPorts: { [.headphones] }, voiceOverRunning: { false }, inCall: { false }),
                notificationCenter: center
            )
        )
        services.speech.speak("Cerca de 590 calorias.", language: "pt-BR", policy: .playEvenIfSilent)

        let unplugged = AVAudioSession.RouteChangeReason.oldDeviceUnavailable.rawValue
        center.post(
            name: AVAudioSession.routeChangeNotification,
            object: nil,
            userInfo: [AVAudioSessionRouteChangeReasonKey: unplugged]
        )

        #expect(!services.speech.isSpeaking)
        #expect(synthesizer.stopCalls == 1)
    }
}
