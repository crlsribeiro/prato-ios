import Testing
@testable import Core

/// Expected values come from the PRD tables or from the formula worked out by hand, never from the code.
/// GET: the kilocalories used in a day with the routine, before rounding.
@Suite("GoalCalculator (RN9 to RN13)")
struct GoalCalculatorTests {
    struct Person: Sendable {
        var sex = BiologicalSex.female
        var age = 30
        var height = 165
        var weightTenths = 680
        var activity = ActivityLevel.none
        var objective = GoalObjective.lose

        var result: GoalResult {
            GoalCalculator.result(
                objective: objective,
                body: BodyMeasures(age: age, heightCm: height, weightTenths: weightTenths, sex: sex),
                activity: activity
            )
        }
    }

    struct Case: Sendable, CustomTestStringConvertible {
        let why: String
        let person: Person
        let goal: Int?
        var note: GoalResult.Note?

        var testDescription: String {
            why
        }
    }

    // MARK: - PRD examples

    @Test("Example a: woman, 30 years, 165 cm, 68 kg, light routine", .tags(.acceptance))
    func exampleA() {
        let result = Person(activity: .light).result

        #expect(result.calories == GoalResult.Calories(goal: 1650, resting: 1400, routine: 1930))
        #expect(result.water?.milliliters == 1600)
        #expect(result.water?.glasses == 6)
        #expect(result.bmi?.tenths == 249)
        #expect(result.bmi?.category == .adequate)
        #expect(result.note == nil)
    }

    @Test("Example b: man, 40 years, 178 cm, 92 kg, no exercise", .tags(.acceptance))
    func exampleB() {
        let result = Person(sex: .male, age: 40, height: 178, weightTenths: 920).result

        #expect(result.calories == GoalResult.Calories(goal: 1750, resting: 1840, routine: 2210))
        #expect(result.water?.milliliters == 2000)
        #expect(result.water?.glasses == 8)
        #expect(result.bmi?.tenths == 290)
        #expect(result.bmi?.category == .overweight)
        #expect(result.note == nil)
    }

    @Test("Example c: woman, 25 years, 160 cm, 47 kg, light routine: no calories", .tags(.acceptance))
    func exampleC() {
        let result = Person(age: 25, height: 160, weightTenths: 470, activity: .light).result

        #expect(result.calories == nil)
        #expect(result.water?.milliliters == 1600)
        #expect(result.water?.glasses == 6)
        #expect(result.bmi?.tenths == 183)
        #expect(result.bmi?.category == .low)
        #expect(result.note == .lowBMI)
    }

    @Test("Example d: man, 43 years, 191 cm, 123 kg, no exercise", .tags(.acceptance))
    func exampleD() {
        let result = Person(sex: .male, age: 43, height: 191, weightTenths: 1230).result

        #expect(result.calories == GoalResult.Calories(goal: 2150, resting: 2210, routine: 2660))
        #expect(result.water?.milliliters == 2000)
        #expect(result.water?.glasses == 8)
        #expect(result.bmi?.tenths == 337)
        #expect(result.bmi?.category == .obesity)
        #expect(result.note == nil)
    }

    // MARK: - PRD edges

    @Test("Edges of the rule", .tags(.acceptance), arguments: [
        Case(why: "keep uses the GET", person: Person(activity: .light, objective: .keep), goal: 1950),
        Case(why: "undisclosed sex", person: Person(sex: .undisclosed, activity: .light), goal: 1750),
        Case(why: "the exact BMI passes 25", person: Person(weightTenths: 681, activity: .light), goal: 1550),
        Case(
            why: "BMI from 18.5 to 19.9",
            person: Person(weightTenths: 530, activity: .light),
            goal: 1700,
            note: .noCut
        ),
        Case(why: "minimum of 1,200", person: Person(age: 45, height: 150, weightTenths: 570), goal: 1200),
        Case(
            why: "60 or more, no reduction",
            person: Person(age: 65, height: 160, weightTenths: 700), goal: 1450, note: .noCut60
        ),
        Case(
            why: "60 or more, BMI below 22",
            person: Person(age: 65, height: 160, weightTenths: 560, objective: .keep), goal: nil, note: .lowBMI
        ),
        Case(
            why: "the same body at 59",
            person: Person(age: 59, height: 160, weightTenths: 560, objective: .keep), goal: 1300
        ),
        Case(
            why: "BMI of exactly 40",
            person: Person(sex: .male, age: 40, height: 170, weightTenths: 1156), goal: nil, note: .highBMI
        ),
        Case(why: "18 already has a goal", person: Person(age: 18, activity: .light), goal: 1700)
    ])
    func edges(edge: Case) {
        #expect(edge.person.result.calories?.goal == edge.goal)
        #expect(edge.person.result.note == edge.note)
    }

    // MARK: - Exact BMI limits

    @Test("The reduction and the exclusions follow the exact BMI, 0.1 kg at a time", arguments: [
        // GET 1,665.6 − 15% = 1,415.76
        Case(why: "below 25", person: Person(age: 18, height: 160, weightTenths: 639), goal: 1400),
        // GET 1,666.8 − 20% = 1,333.44. With Double this BMI is 24.999… and the goal would be 1,400.
        Case(why: "25", person: Person(age: 18, height: 160, weightTenths: 640), goal: 1350),
        Case(why: "above 25", person: Person(age: 18, height: 160, weightTenths: 641), goal: 1350),
        // GET 1,512
        Case(why: "below 20", person: Person(age: 18, height: 160, weightTenths: 511), goal: 1500, note: .noCut),
        // GET 1,513.2 − 15% = 1,286.22
        Case(why: "20", person: Person(age: 18, height: 160, weightTenths: 512), goal: 1300),
        Case(why: "above 20", person: Person(age: 18, height: 160, weightTenths: 513), goal: 1300),
        Case(why: "below 18.5", person: Person(height: 200, weightTenths: 739), goal: nil, note: .lowBMI),
        // GET (740 + 1,250 − 150 − 161) × 1.2 = 2,014.8
        Case(why: "18.5", person: Person(height: 200, weightTenths: 740), goal: 2000, note: .noCut),
        Case(why: "above 18.5", person: Person(height: 200, weightTenths: 741), goal: 2000, note: .noCut),
        // GET (1,155 + 1,062.5 − 200 + 5) × 1.2 = 2,427; − 20% = 1,941.6
        Case(
            why: "below 40",
            person: Person(sex: .male, age: 40, height: 170, weightTenths: 1155), goal: 1950
        ),
        Case(
            why: "above 40",
            person: Person(sex: .male, age: 40, height: 170, weightTenths: 1157), goal: nil, note: .highBMI
        )
    ])
    func exactLimits(limit: Case) {
        #expect(limit.person.result.calories?.goal == limit.goal)
        #expect(limit.person.result.note == limit.note)
    }

    @Test("Without a goal for the BMI, the water and the BMI are still there")
    func highIndexKeepsWaterAndIndex() {
        let result = Person(sex: .male, age: 40, height: 170, weightTenths: 1156, objective: .keep).result

        #expect(result.calories == nil)
        #expect(result.water?.milliliters == 2000)
        #expect(result.bmi?.tenths == 400)
        #expect(result.note == .highBMI)
    }

    // MARK: - Age and health

    @Test("At 17 there is no number at all; at 18 there is", .tags(.acceptance))
    func adultAge() {
        #expect(Person(age: 17, activity: .light).result == GoalCalculator.minor)
        #expect(GoalCalculator.minor == GoalResult(calories: nil, water: nil, bmi: nil, note: .minor))
        #expect(Person(age: 18, activity: .light).result.calories != nil)
    }

    @Test("A health answer hides every number", .tags(.acceptance))
    func healthHasNoNumbers() {
        #expect(GoalCalculator.health == GoalResult(calories: nil, water: nil, bmi: nil, note: .health))
    }

    @Test("At 60 the reduction ends")
    func reductionEndsAtSixty() {
        // 59: GET 1,492.8 − 20% = 1,194.24, raised to the minimum. 60: GET 1,486.8.
        let at59 = Person(age: 59, height: 160, weightTenths: 700).result
        let at60 = Person(age: 60, height: 160, weightTenths: 700).result

        #expect(at59.calories?.goal == 1200)
        #expect(at59.note == nil)
        #expect(at60.calories?.goal == 1500)
        #expect(at60.note == .noCut60)
    }

    // MARK: - Rounding

    @Test("An exact half goes up; just below it goes down")
    func rounding() {
        // TMB 1,187.5 and GET 1,425; with 0.1 kg less, 1,186.5 and 1,423.8.
        let half = Person(age: 40, height: 162, weightTenths: 536, objective: .keep).result
        let below = Person(age: 40, height: 162, weightTenths: 535, objective: .keep).result

        #expect(half.calories == GoalResult.Calories(goal: 1450, resting: 1190, routine: 1450))
        #expect(below.calories == GoalResult.Calories(goal: 1400, resting: 1190, routine: 1400))
    }

    @Test("Without a reduction, the routine repeats the goal")
    func routineRepeatsGoal() {
        let calories = Person(activity: .light, objective: .keep).result.calories

        #expect(calories == GoalResult.Calories(goal: 1950, resting: 1400, routine: 1950))
    }

    @Test("The four routines", arguments: [
        // TMB 1,400.25 × 1.2 = 1,680.3 · × 1.375 = 1,925.3 · × 1.55 = 2,170.4 · × 1.725 = 2,415.4
        (ActivityLevel.none, 1700), (.light, 1950), (.moderate, 2150), (.high, 2400)
    ])
    func routines(activity: ActivityLevel, goal: Int) {
        #expect(Person(activity: activity, objective: .keep).result.calories?.goal == goal)
    }

    // MARK: - Minimum and largest reduction

    @Test("The minimum stops the reduction, and never passes the GET", arguments: [
        // GET 1,674 − 20% = 1,339.2
        Case(why: "1,500 for men", person: Person(sex: .male, age: 50, height: 160, weightTenths: 640), goal: 1500),
        // GET 1,634.4 − 20% = 1,307.5
        Case(
            why: "1,500 for undisclosed",
            person: Person(sex: .undisclosed, age: 40, height: 160, weightTenths: 640), goal: 1500
        ),
        // GET 1,104.3
        Case(
            why: "GET below the minimum",
            person: Person(age: 55, height: 145, weightTenths: 450), goal: 1100, note: .noCut
        ),
        // GET 1,210.2: the minimum of 1,200 is the same number after rounding.
        Case(
            why: "rounding cancels the reduction",
            person: Person(age: 45, height: 150, weightTenths: 457), goal: 1200, note: .noCut
        ),
        // GET 1,050.3
        Case(
            why: "60 or more, GET below the minimum",
            person: Person(age: 70, height: 145, weightTenths: 470), goal: 1050, note: .noCut60
        )
    ])
    func minimum(limit: Case) {
        #expect(limit.person.result.calories?.goal == limit.goal)
        #expect(limit.person.result.note == limit.note)
    }

    @Test("A canceled reduction shows the same number twice")
    func canceledReductionRepeatsGoal() {
        let calories = Person(age: 55, height: 145, weightTenths: 450).result.calories

        #expect(calories == GoalResult.Calories(goal: 1100, resting: 920, routine: 1100))
    }

    @Test("The 15% reduction also stops at 500 kcal")
    func largestReduction() {
        // BMI 24.5; GET 2,652.5 × 1.725 = 4,575.6; 15% would be 686.
        let result = Person(sex: .male, age: 18, height: 230, weightTenths: 1300, activity: .high).result

        #expect(result.calories?.goal == 4100)
    }

    // MARK: - GET below 800 kcal

    @Test("Below 800 kcal the formula is not enough: no calories, but water and BMI", arguments: GoalObjective.allCases)
    func tooLowForAGoal(objective: GoalObjective) {
        // GET 771.3
        let result = Person(age: 90, height: 135, weightTenths: 410, objective: objective).result

        #expect(result.calories == nil)
        #expect(result.water?.milliliters == 1600)
        #expect(result.bmi?.tenths == 224)
        #expect(result.note == .highBMI)
    }

    @Test("The 800 kcal limit uses the exact GET")
    func exactLowestRoutine() {
        // GET 800.1 and 798.9: both would round to 800.
        #expect(Person(age: 90, height: 135, weightTenths: 434).result.calories?.goal == 800)
        #expect(Person(age: 90, height: 135, weightTenths: 433).result.calories == nil)
    }
}
