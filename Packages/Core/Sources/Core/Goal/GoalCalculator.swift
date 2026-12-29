public enum GoalObjective: String, Codable, Sendable, CaseIterable {
    case lose
    case keep
}

/// Days of exercise in a week (RN7).
public enum ActivityLevel: String, Codable, Sendable, CaseIterable {
    /// No day.
    case none
    /// 1 or 2 days.
    case light
    /// 3 to 5 days.
    case moderate
    /// 6 or 7 days.
    case high
}

/// What the result screen shows. A missing number is never shown.
public struct GoalResult: Equatable, Sendable {
    /// Kilocalories, already rounded (RN13).
    public struct Calories: Equatable, Sendable {
        public let goal: Int
        /// What the body uses at rest.
        public let resting: Int
        /// What the body uses with the routine. The same as `goal` when there is no reduction.
        public let routine: Int
    }

    /// Why there is no goal, or why there is no reduction.
    public enum Note: Sendable {
        case noCut
        case noCut60
        case lowBMI
        /// Also when the formula gives a number too low to be used as a goal.
        case highBMI
        case health
        case minor
    }

    public let calories: Calories?
    public let water: WaterTarget?
    public let bmi: BodyMassIndex?
    public let note: Note?
}

enum GoalRules {
    static let adultAge = 18
    static let olderAge = 60
}

/// Daily estimate: Mifflin-St Jeor with the real weight, the routine and the objective (RN10 to RN13).
public enum GoalCalculator {
    /// Younger than this, the questionnaire ends at the age (RN9).
    public static let minimumAge = GoalRules.adultAge

    /// Under 18 there are no numbers at all (RN9).
    public static let minor = GoalResult(calories: nil, water: nil, bmi: nil, note: .minor)
    /// Any health answer other than "none of them" (RN8, RN16).
    public static let health = GoalResult(calories: nil, water: nil, bmi: nil, note: .health)

    public static func result(
        objective: GoalObjective,
        body: BodyMeasures,
        activity: ActivityLevel
    ) -> GoalResult {
        guard body.age >= GoalRules.adultAge else { return minor }

        let routine = Energy.routine(body: body, activity: activity)
        if let note = exclusion(body: body, routine: routine) {
            return result(body: body, calories: nil, note: note)
        }

        let cut = objective == .lose ? reduction(body: body, routine: routine) : .notAsked
        let calories = roundedCalories(body: body, routine: routine, target: cut.target ?? routine)
        // The minimum or the rounding can also cancel the reduction: the person needs to know.
        let wasCanceled = cut.target != nil && calories.goal == routine.rounded(to: goalStep)
        return result(body: body, calories: calories, note: wasCanceled ? .noCut : cut.note)
    }

    // MARK: - Exclusions

    private static let highIndexTenths = 400
    /// Below this, the formula alone is not enough.
    private static let lowestRoutine = Energy(kcal: 800)

    private static func exclusion(body: BodyMeasures, routine: Energy) -> GoalResult.Note? {
        if BodyMassIndex(body: body).category == .low {
            return .lowBMI
        }
        let hasHighIndex = !ExactIndex(body: body).isBelow(tenths: highIndexTenths)
        return hasHighIndex || routine < lowestRoutine ? .highBMI : nil
    }

    // MARK: - Reduction (RN11, RN12)

    private enum Reduction {
        case notAsked
        case refused(GoalResult.Note)
        case applied(Energy)

        var target: Energy? {
            if case let .applied(target) = self {
                target
            } else {
                nil
            }
        }

        var note: GoalResult.Note? {
            if case let .refused(note) = self {
                note
            } else {
                nil
            }
        }
    }

    private static let largestCut = Energy(kcal: 500)

    private static func reduction(body: BodyMeasures, routine: Energy) -> Reduction {
        let index = ExactIndex(body: body)
        if body.age >= GoalRules.olderAge {
            return .refused(.noCut60)
        }
        if index.isBelow(tenths: 200) {
            return .refused(.noCut)
        }

        let percent = index.isBelow(tenths: 250) ? 15 : 20
        let reduced = routine - min(routine.percent(percent), largestCut)
        return .applied(min(max(reduced, minimum(for: body.sex)), routine))
    }

    private static func minimum(for sex: BiologicalSex) -> Energy {
        switch sex {
        case .female: Energy(kcal: 1200)
        case .male, .undisclosed: Energy(kcal: 1500)
        }
    }

    // MARK: - Result

    private static let goalStep = 50
    private static let spentStep = 10

    private static func roundedCalories(body: BodyMeasures, routine: Energy, target: Energy) -> GoalResult.Calories {
        let goal = target.rounded(to: goalStep)
        let hasCut = goal < routine.rounded(to: goalStep)
        return GoalResult.Calories(
            goal: goal,
            resting: Energy.resting(body: body).rounded(to: spentStep),
            routine: hasCut ? routine.rounded(to: spentStep) : goal
        )
    }

    private static func result(
        body: BodyMeasures,
        calories: GoalResult.Calories?,
        note: GoalResult.Note?
    ) -> GoalResult {
        GoalResult(
            calories: calories,
            water: WaterTarget(sex: body.sex),
            bmi: BodyMassIndex(body: body),
            note: note
        )
    }
}

/// Energy in 1/3,200 of a kilocalorie. In this unit the formula, the routine factors and the
/// 15% and 20% reductions are all whole numbers.
private struct Energy: Comparable {
    private static let unitsPerKcal = 3200

    private let units: Int

    private init(units: Int) {
        self.units = units
    }

    init(kcal: Int) {
        units = kcal * Self.unitsPerKcal
    }

    static func resting(body: BodyMeasures) -> Self {
        Self(units: restingQuarters(body) * (unitsPerKcal / 4))
    }

    static func routine(body: BodyMeasures, activity: ActivityLevel) -> Self {
        // A quarter of a kcal times 1/40 is 1/160 of a kcal: 20 units.
        Self(units: restingQuarters(body) * fortieths(activity) * (unitsPerKcal / 160))
    }

    /// 10 × kg + 6.25 × cm − 5 × age + constant, in quarters of a kilocalorie.
    private static func restingQuarters(_ body: BodyMeasures) -> Int {
        let constant = switch body.sex {
        case .female: -161
        case .male: 5
        case .undisclosed: -78
        }
        return 4 * body.weightTenths + 25 * body.heightCm - 20 * body.age + 4 * constant
    }

    /// 1.2, 1.375, 1.55 and 1.725.
    private static func fortieths(_ activity: ActivityLevel) -> Int {
        switch activity {
        case .none: 48
        case .light: 55
        case .moderate: 62
        case .high: 69
        }
    }

    /// Exact for multiples of 5 over the routine, which is always a multiple of 20 units.
    func percent(_ percent: Int) -> Self {
        Self(units: units * percent / 100)
    }

    /// Nearest multiple of `step` kilocalories, half up, always from the exact value.
    func rounded(to step: Int) -> Int {
        let stepUnits = step * Self.unitsPerKcal
        return (2 * units + stepUnits) / (2 * stepUnits) * step
    }

    static func < (lhs: Self, rhs: Self) -> Bool {
        lhs.units < rhs.units
    }

    static func - (lhs: Self, rhs: Self) -> Self {
        Self(units: lhs.units - rhs.units)
    }
}
