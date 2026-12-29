import Foundation

/// Reads the measures typed in the questionnaire (RN5). Digit by digit, never through `Double`.
/// Comma and dot are both the decimal separator; there is no thousands separator.
public enum MeasureInput {
    public enum Field: Sendable {
        case age
        case height
        case weight
    }

    // MARK: - Reading

    public static func age(_ text: String) -> Int? {
        guard let number = Number(text), number.separator == nil else { return nil }
        return number.rounded(decimals: 0).flatMap { accepted($0, in: BodyMeasures.ageRange) }
    }

    /// "165" or "1,65": below 3 it is meters.
    public static func heightCm(_ text: String) -> Int? {
        guard let number = Number(text), let whole = Int(number.whole) else { return nil }
        let centimeters = number.rounded(decimals: whole < 3 ? 2 : 0)
        return centimeters.flatMap { accepted($0, in: BodyMeasures.heightRange) }
    }

    /// "68,1" is 681.
    public static func weightTenths(_ text: String) -> Int? {
        Number(text)?.rounded(decimals: 1).flatMap { accepted($0, in: BodyMeasures.weightRange) }
    }

    private static func accepted(_ value: Int, in range: ClosedRange<Int>) -> Int? {
        range.contains(value) ? value : nil
    }

    // MARK: - Typing and pasting

    /// What stays in the field after typing or pasting. Anything that is not a number changes nothing.
    public static func filtered(_ new: String, previous: String, field: Field) -> String {
        guard !new.isEmpty else { return "" }
        guard let number = Number(new) else { return previous }

        switch field {
        case .age:
            return number.separator == nil ? number.text : previous
        case .height:
            return number.text
        case .weight:
            guard number.decimals.count > 1 else { return number.text }
            // One more character is typing, and the field is full. More than that was pasted.
            let isTyping = new.count == previous.count + 1
            return isTyping ? previous : roundedToTenths(number) ?? previous
        }
    }

    private static func roundedToTenths(_ number: Number) -> String? {
        guard let separator = number.separator, let tenths = number.rounded(decimals: 1) else { return nil }
        let rounded = "\(tenths / 10)\(separator)\(tenths % 10)"
        return Number(rounded) == nil ? nil : rounded
    }
}

/// Up to three digits, then at most one separator with decimals. While typing, a side can be empty
/// ("1," or ",65"). Three digits hold every measure, and keep the arithmetic far from overflowing.
private struct Number {
    let text: String
    let whole: Substring
    let separator: Character?
    let decimals: Substring

    init?(_ raw: String) {
        text = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return nil }

        let separatorIndex = text.firstIndex { $0 == "," || $0 == "." }
        if let separatorIndex {
            whole = text[..<separatorIndex]
            separator = text[separatorIndex]
            decimals = text[text.index(after: separatorIndex)...]
        } else {
            whole = text[...]
            separator = nil
            decimals = ""
        }
        guard whole.count <= 3, (whole + decimals).allSatisfy(Self.digits.contains) else { return nil }
    }

    /// The value times 10 for each decimal, half up: "68,05" with one decimal is 681.
    /// `nil` without a whole part.
    func rounded(decimals count: Int) -> Int? {
        guard !whole.isEmpty else { return nil }
        let kept = decimals.prefix(count)
        let zeros = String(repeating: "0", count: count - kept.count)
        let next = decimals.dropFirst(count).first ?? "0"
        return Int(whole + kept + zeros).flatMap { next >= "5" ? $0 + 1 : $0 }
    }

    private static let digits = Set("0123456789")
}
