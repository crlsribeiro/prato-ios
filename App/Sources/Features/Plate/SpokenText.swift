import Core
import Foundation

/// The sentence the app says and shows in the caption (RN9), from the String Catalog.
enum SpokenText {
    /// Voice language for the app language: Portuguese or English.
    static var language: String {
        voiceLanguage(forLocalization: Bundle.main.preferredLocalizations.first ?? "en")
    }

    /// - Parameter name: only for the first automatic speech of the day (login, RN6). It goes in as an
    ///   argument, never inside the format, so a name with "%" does not break the sentence.
    static func make(_ summary: SpokenSummary, name: String? = nil, bundle: Bundle = .main) -> String {
        var arguments: [any CVarArg] = switch summary.confidence {
        case .weighed: [summary.kcal, summary.protein, summary.carbs, summary.fat]
        case .photo: [summary.kcalLow, summary.kcalHigh, summary.protein, summary.carbs, summary.fat]
        }
        var key = summary.confidence == .weighed ? "speech.weighed" : "speech.photo"
        if let name {
            key += ".named"
            arguments.insert(name, at: 0)
        }
        return String(format: bundle.localizedString(forKey: key, value: nil, table: nil), arguments: arguments)
    }

    static func voiceLanguage(forLocalization localization: String) -> String {
        localization.hasPrefix("pt") ? "pt-BR" : "en-US"
    }
}
