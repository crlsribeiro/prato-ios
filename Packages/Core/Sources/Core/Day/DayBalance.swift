/// How the total of the day compares to the goal (RN21). Never says how much went over (RN25).
public enum DayBalance: Equatable, Sendable {
    /// Calories still missing.
    case left(Int)
    case near
    case above

    /// Up to this difference, more or less, the day is close to the goal.
    static let margin = 50

    public init(goal: Int, eaten: Int) {
        let missing = goal - eaten
        if missing > Self.margin {
            self = .left(missing)
        } else if missing < -Self.margin {
            self = .above
        } else {
            self = .near
        }
    }
}
