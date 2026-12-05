import Core
import Foundation

/// The sentence the app says and shows in the caption (RN9), from the String Catalog.
enum SpokenText {
    /// Voice language for the app language: Portuguese or English.
    static var language: String {
        voiceLanguage(forLocalization: Bundle.main.preferredLocalizations.first ?? "en")
    }

    static func make(_ summary: SpokenSummary, bundle: Bundle = .main) -> String {
        switch summary.confidence {
        case .weighed:
            let format = bundle.localizedString(forKey: "speech.weighed", value: nil, table: nil)
            return String(format: format, summary.kcal, summary.protein, summary.carbs, summary.fat)
        case .photo:
            let format = bundle.localizedString(forKey: "speech.photo", value: nil, table: nil)
            return String(
                format: format,
                summary.kcalLow,
                summary.kcalHigh,
                summary.protein,
                summary.carbs,
                summary.fat
            )
        }
    }

    static func voiceLanguage(forLocalization localization: String) -> String {
        localization.hasPrefix("pt") ? "pt-BR" : "en-US"
    }
}
