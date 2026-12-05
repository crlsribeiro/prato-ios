import Foundation

/// The three macronutrients shown on the plate and day screens.
public enum MacroKind: Sendable, CaseIterable {
    case protein
    case carbs
    case fat

    var titleKey: String {
        switch self {
        case .protein: "macro.protein"
        case .carbs: "macro.carbs"
        case .fat: "macro.fat"
        }
    }

    /// "38 g", or "~38 g" when the value is an estimate without weight.
    /// A no-break space keeps the number and the unit on the same line.
    static func valueText(grams: Int, isApproximate: Bool, locale: Locale) -> String {
        let prefix = isApproximate ? "~" : ""
        return prefix + NumberText.integer(grams, locale: locale) + "\u{00A0}g"
    }
}
