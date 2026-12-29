/// Body mass index (RN15): classified by the exact value, shown with one truncated decimal.
public struct BodyMassIndex: Equatable, Sendable {
    public enum Category: Sendable {
        case low
        case adequate
        case overweight
        case obesity
    }

    /// The ranges change at 60 (Lipschitz). The older scale has no obesity range.
    public enum Scale: Sendable {
        case adult
        case sixtyPlus

        /// Where each range meets the next one, in tenths, to draw the scale.
        public var limits: [Int] {
            switch self {
            case .adult: [185, 250, 300]
            case .sixtyPlus: [220, 270]
            }
        }
    }

    /// 24.98 is 249, shown as "24,9".
    public let tenths: Int
    public let category: Category
    public let scale: Scale

    /// - Parameter body: measures the questionnaire accepts, so the height is never zero.
    public init(body: BodyMeasures) {
        let exact = ExactIndex(body: body)
        tenths = exact.truncatedTenths
        scale = body.age >= GoalRules.olderAge ? .sixtyPlus : .adult
        category = switch scale {
        case .adult: Self.adultCategory(exact)
        case .sixtyPlus: Self.sixtyPlusCategory(exact)
        }
    }

    private static func adultCategory(_ index: ExactIndex) -> Category {
        if index.isBelow(tenths: 185) {
            return .low
        }
        if index.isBelow(tenths: 250) {
            return .adequate
        }
        return index.isBelow(tenths: 300) ? .overweight : .obesity
    }

    /// 27 itself is still adequate.
    private static func sixtyPlusCategory(_ index: ExactIndex) -> Category {
        if index.isBelow(tenths: 220) {
            return .low
        }
        return index.isAbove(tenths: 270) ? .overweight : .adequate
    }
}

/// Weight ÷ height², kept as a fraction: comparing it with a limit never divides nor rounds.
struct ExactIndex {
    /// Tenths of the index = `numerator / denominator`.
    private let numerator: Int
    private let denominator: Int

    init(body: BodyMeasures) {
        numerator = 10000 * body.weightTenths
        denominator = body.heightCm * body.heightCm
    }

    var truncatedTenths: Int {
        numerator / denominator
    }

    func isBelow(tenths limit: Int) -> Bool {
        numerator < limit * denominator
    }

    func isAbove(tenths limit: Int) -> Bool {
        numerator > limit * denominator
    }
}
