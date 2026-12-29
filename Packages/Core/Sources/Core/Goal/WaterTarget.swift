/// Water to drink in a day (RN17). It depends only on the sex, never on the weight.
public struct WaterTarget: Equatable, Sendable {
    public static let glassMilliliters = 250

    public let milliliters: Int

    public init(sex: BiologicalSex) {
        milliliters = switch sex {
        case .female: 1600
        case .male: 2000
        case .undisclosed: 1800
        }
    }

    /// The amount already kept in a `GoalPeriod`.
    public init(milliliters: Int) {
        self.milliliters = milliliters
    }

    /// Rounded to the nearest whole glass.
    public var glasses: Int {
        (milliliters + Self.glassMilliliters / 2) / Self.glassMilliliters
    }
}
