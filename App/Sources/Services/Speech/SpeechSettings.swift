import Foundation

/// The "Speak result" setting (RN10): a user preference, on by default, not a feature flag.
enum SpeechSettings {
    /// UserDefaults entry shared with `@AppStorage` in the settings sheet.
    static let speakResultEntry = "settings.speakResult"
    static let speakResultDefault = true

    static func speakResult(in defaults: UserDefaults) -> Bool {
        defaults.object(forKey: speakResultEntry) as? Bool ?? speakResultDefault
    }
}
