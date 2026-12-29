import Testing
@testable import Core

/// What is still missing for the goal, without blame (RN21, RN25).
@Suite("Day · Balance")
struct DayBalanceTests {
    @Test("Perto e acima da meta: 50 kcal de margem para os dois lados", .tags(.acceptance), arguments: [
        (0, DayBalance.left(1650)),
        (1070, .left(580)),
        (1590, .left(60)),
        (1599, .left(51)),
        (1600, .near),
        (1650, .near),
        (1700, .near),
        (1701, .above),
        (1710, .above),
        (4000, .above)
    ])
    func goalOf1650(eaten: Int, expected: DayBalance) {
        #expect(DayBalance(goal: 1650, eaten: eaten) == expected)
    }

    @Test("What is missing is always more than the margin, and goes with the total to the goal")
    func sweep() {
        for eaten in stride(from: 0, through: 3000, by: 10) {
            if case let .left(kcal) = DayBalance(goal: 1650, eaten: eaten) {
                #expect(kcal > DayBalance.margin)
                #expect(kcal + eaten == 1650)
            }
        }
    }
}
