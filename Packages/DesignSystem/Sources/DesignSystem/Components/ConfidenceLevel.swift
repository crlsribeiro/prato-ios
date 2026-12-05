import Foundation

/// How sure a number is, as the design system draws it.
/// Mirrors `Core.Confidence` so the design system does not depend on the domain package.
public enum ConfidenceLevel: Sendable, CaseIterable {
    /// No weight: the number is a range from typical portions.
    case photo
    /// Real weight from the scale: a single number.
    case weighed
}

/// Number formatting shared by the components. Takes the locale so it is testable.
enum NumberText {
    static func integer(_ value: Int, locale: Locale) -> String {
        value.formatted(.number.locale(locale))
    }
}
