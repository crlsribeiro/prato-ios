import Core

/// What the weight sheet shows under the field while the user types (RN6).
enum WeightFeedback: Equatable {
    /// Nothing usable yet: "Type grams (482) or kilograms (0,482)."
    case hint
    /// Valid: "= 482 g", always shown before calculating.
    case conversion(grams: Int)
    /// Outside 50 g to 2 kg: nothing is calculated or spoken.
    case outOfRange(grams: Int, tooHigh: Bool)

    init(_ text: String) {
        switch WeightInput.parse(text) {
        case .empty, .unreadable:
            self = .hint
        case let .valid(grams):
            self = .conversion(grams: grams)
        case let .outOfRange(grams):
            self = .outOfRange(grams: grams, tooHigh: grams > WeightInput.validRange.upperBound)
        }
    }

    var canCalculate: Bool {
        if case .conversion = self { return true }
        return false
    }

    var isOutOfRange: Bool {
        if case .outOfRange = self { return true }
        return false
    }
}
