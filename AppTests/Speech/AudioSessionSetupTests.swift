import AVFoundation
import Core
import Testing
@testable import Prato

/// D8: the audio category follows the policy chosen by `SpeechPolicy`.
@Suite("Audio session setup")
struct AudioSessionSetupTests {
    @Test("Without headphones the voice respects the silent switch and mixes with other audio")
    func respectSilentSwitch() {
        let setup = AudioSessionSetup(policy: .respectSilentSwitch)

        #expect(setup.category == .ambient)
        #expect(setup.mode == .default)
        #expect(setup.options.isEmpty)
    }

    @Test("With headphones or Listen again the voice plays even if silent and ducks other audio")
    func playEvenIfSilent() {
        let setup = AudioSessionSetup(policy: .playEvenIfSilent)

        #expect(setup.category == .playback)
        #expect(setup.mode == .spokenAudio)
        #expect(setup.options == [.duckOthers])
    }
}

/// Headphones are a private route; AirPlay may be a speaker in the living room (D8).
@Suite("Audio route")
struct AudioRouteTests {
    @Test("Private listening outputs count as headphones", arguments: [
        AVAudioSession.Port.headphones,
        .bluetoothA2DP,
        .bluetoothLE,
        .bluetoothHFP,
        .usbAudio,
        .carAudio
    ])
    func privateOutputs(port: AVAudioSession.Port) {
        #expect(AudioRoute.isPrivate(outputs: [port]))
    }

    @Test("Speakers, AirPlay and screens do not count as headphones", arguments: [
        [AVAudioSession.Port.builtInSpeaker],
        [.builtInReceiver],
        [.airPlay],
        [.HDMI],
        [.lineOut],
        []
    ])
    func publicOutputs(ports: [AVAudioSession.Port]) {
        #expect(!AudioRoute.isPrivate(outputs: ports))
    }

    @Test("Any private output in a mixed route counts as headphones")
    func mixedRoute() {
        #expect(AudioRoute.isPrivate(outputs: [.builtInSpeaker, .bluetoothA2DP]))
    }

    @Test("Only a device that went away stops the voice (headphones unplugged)")
    func stopsWhenDeviceGoesAway() {
        #expect(AudioRoute.stopsSpeaking(after: .oldDeviceUnavailable))
        #expect(!AudioRoute.stopsSpeaking(after: .newDeviceAvailable))
        #expect(!AudioRoute.stopsSpeaking(after: .categoryChange))
        #expect(!AudioRoute.stopsSpeaking(after: nil))
    }
}
