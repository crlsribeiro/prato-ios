import Testing
@testable import Core

@Suite("GoalCalculator, sweep of the accepted measures")
struct GoalSweepTests {
    /// The routine factors times 1,000, written again here so the check does not depend on the code.
    private static let factors: [(level: ActivityLevel, thousandths: Int)] = [
        (.none, 1200), (.light, 1375), (.moderate, 1550), (.high, 1725)
    ]

    @Test(
        "The goal is missing or at least 800, a multiple of 50 and never above the rounded GET",
        arguments: BiologicalSex.allCases,
        [18, 25, 40, 59, 60, 75, 90, 120]
    )
    func goalIsAlwaysSafe(sex: BiologicalSex, age: Int) {
        var mistakes: [String] = []
        var goals = 0
        for height in stride(from: 120, through: 230, by: 5) {
            for weight in stride(from: 300, through: 3000, by: 13) {
                let body = BodyMeasures(age: age, heightCm: height, weightTenths: weight, sex: sex)
                for factor in Self.factors {
                    let limit = roundedRoutine(body: body, thousandths: factor.thousandths)
                    for objective in GoalObjective.allCases {
                        let result = GoalCalculator.result(objective: objective, body: body, activity: factor.level)
                        guard let goal = result.calories?.goal else { continue }
                        goals += 1
                        if goal < 800 || !goal.isMultiple(of: 50) || goal > limit {
                            mistakes.append("\(body), \(factor.level), \(objective): \(goal), GET \(limit)")
                        }
                    }
                }
            }
        }

        #expect(goals > 0)
        #expect(mistakes.isEmpty, "\(mistakes.prefix(5))")
    }

    /// RN10 in hundredths of a kilocalorie, rounded to 50 kcal, half up.
    private func roundedRoutine(body: BodyMeasures, thousandths: Int) -> Int {
        let constant = switch body.sex {
        case .female: -161
        case .male: 5
        case .undisclosed: -78
        }
        let resting = 100 * body.weightTenths + 625 * body.heightCm - 500 * body.age + 100 * constant
        let step = 50 * 100 * 1000
        return (2 * resting * thousandths + step) / (2 * step) * 50
    }
}
