import Foundation

/// Result of reading the weight the user typed.
public enum WeightParseResult: Equatable, Sendable {
    case empty
    case unreadable
    case outOfRange(grams: Int)
    case valid(grams: Int)
}

/// Reads a typed plate weight (RN6).
///
/// Accepts grams ("482") or kilos ("0,482"); with no unit, a value below 10 is kilos.
/// A "g" or "kg" at the end decides the unit. Comma and dot both work as the decimal
/// separator; a dot followed by three digits after a non-zero number is a thousands
/// separator ("1.240"). No `NumberFormatter`, so the result is the same on every platform.
public enum WeightInput {
    /// [PREMISSA] 50 g to 2 kg.
    public static let validRange: ClosedRange<Int> = 50 ... 2000

    /// Above this, a value is clearly not a plate; it avoids overflowing `Int`.
    private static let maxGrams = 1_000_000.0
    private static let kilosThreshold = 10.0

    public static func parse(_ text: String) -> WeightParseResult {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        guard !trimmed.isEmpty else { return .empty }

        let (numberText, unit) = splitUnit(trimmed)
        guard let value = number(from: numberText), value > 0 else { return .unreadable }

        let grams = Int(min(toGrams(value, unit: unit), maxGrams).rounded())
        return validRange.contains(grams) ? .valid(grams: grams) : .outOfRange(grams: grams)
    }

    private enum Unit {
        case grams
        case kilos
        case unknown
    }

    private static func splitUnit(_ text: String) -> (number: String, unit: Unit) {
        if text.hasSuffix("kg") {
            return (String(text.dropLast(2)).trimmingCharacters(in: .whitespaces), .kilos)
        }
        if text.hasSuffix("g") {
            return (String(text.dropLast()).trimmingCharacters(in: .whitespaces), .grams)
        }
        return (text, .unknown)
    }

    private static func toGrams(_ value: Double, unit: Unit) -> Double {
        switch unit {
        case .grams: value
        case .kilos: value * 1000
        case .unknown: value < kilosThreshold ? value * 1000 : value
        }
    }

    /// Turns "1.240,5", "0,482" or "482" into a `Double`. Returns `nil` for anything else.
    private static func number(from text: String) -> Double? {
        let allowed = Set("0123456789,.")
        guard !text.isEmpty, text.allSatisfy(allowed.contains) else { return nil }

        let commas = text.count(where: { $0 == "," })
        let dots = text.count(where: { $0 == "." })

        switch (commas, dots) {
        case (0, 0):
            return Double(text)
        case (1, 0):
            return decimal(text.replacingOccurrences(of: ",", with: "."))
        case (0, 1):
            return isThousandsGroup(text) ? Double(text.replacingOccurrences(of: ".", with: "")) : decimal(text)
        case (1, 1):
            return mixedSeparators(text)
        default:
            return nil
        }
    }

    /// "1.240" (dot + three digits after a non-zero number) is 1240, not 1.24.
    private static func isThousandsGroup(_ text: String) -> Bool {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, let whole = Int(parts[0]) else { return false }
        return whole > 0 && parts[1].count == 3
    }

    /// With both separators, the last one is the decimal separator ("1.240,5").
    private static func mixedSeparators(_ text: String) -> Double? {
        guard let comma = text.firstIndex(of: ","), let dot = text.firstIndex(of: ".") else { return nil }
        let normalized = comma > dot
            ? text.replacingOccurrences(of: ".", with: "").replacingOccurrences(of: ",", with: ".")
            : text.replacingOccurrences(of: ",", with: "")
        return decimal(normalized)
    }

    /// Needs digits on both sides of the dot ("0.482"), so "," or "5." alone are rejected.
    private static func decimal(_ text: String) -> Double? {
        let parts = text.split(separator: ".", omittingEmptySubsequences: false)
        guard parts.count == 2, !parts[0].isEmpty, !parts[1].isEmpty else { return nil }
        return Double(text)
    }
}
