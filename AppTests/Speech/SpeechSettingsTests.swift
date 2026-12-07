import Core
import Foundation
import Testing
@testable import Prato

/// "Speak result" setting (on by default) and the one-time silent switch tip.
@MainActor
@Suite("Speech settings")
struct SpeechSettingsTests {
    private func makeDefaults() throws -> UserDefaults {
        let name = "speech-settings-tests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    @Test("Speak result is on until the user turns it off")
    func onByDefault() throws {
        #expect(SpeechSettings.speakResult(in: try makeDefaults()))
    }

    @Test("Turning it off is remembered")
    func turnedOff() throws {
        let defaults = try makeDefaults()

        defaults.set(false, forKey: SpeechSettings.speakResultEntry)

        #expect(!SpeechSettings.speakResult(in: defaults))
    }

    @Test("The silent switch tip is only for results spoken without headphones", arguments: [
        (SpeechAction.speak(.respectSilentSwitch), true),
        (.speak(.playEvenIfSilent), false),
        (.announceWithVoiceOver, false),
        (.none, false)
    ])
    func silentTipRule(action: SpeechAction, shows: Bool) {
        #expect(SilentModeTip.applies(after: action) == shows)
    }

    nonisolated static let footer = "No modo silencioso o Prato não fala, a não ser que você use fones. "
        + "Você sempre pode tocar em Ouvir de novo."

    @Test("Settings and tip texts match the design in Portuguese", arguments: [
        ("settings.title", "Ajustes"),
        ("settings.speak", "Falar resultado"),
        ("settings.speak.footer", footer),
        ("speech.silentTip", "No silencioso eu não falo. Toque em Ouvir de novo.")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
