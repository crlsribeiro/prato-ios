import Foundation
import Testing
@testable import Core

/// Goals used here, from the PRD tables: woman, 165 cm, 68 kg, light routine, 30 years old.
/// Lose = 1,650 kcal; with 68.1 kg = 1,550 kcal; keep = 1,950 kcal. Water = 1,600 ml.
@Suite("GoalRecord (RN24, RN37)")
struct GoalRecordTests {
    private let monday: LocalDay
    private let tuesday: LocalDay
    private let wednesday: LocalDay

    init() throws {
        monday = try #require(LocalDay(year: 2026, month: 12, day: 28))
        tuesday = try #require(LocalDay(year: 2026, month: 12, day: 29))
        wednesday = try #require(LocalDay(year: 2026, month: 12, day: 30))
    }

    private func answers(
        objective: GoalObjective = .lose,
        age: Int = 30,
        weightTenths: Int = 680,
        after previous: GoalAnswers? = nil,
        on day: LocalDay
    ) -> GoalAnswers {
        GoalAnswers(
            objective: objective,
            body: BodyMeasures(age: age, heightCm: 165, weightTenths: weightTenths, sex: .female),
            activity: .light,
            after: previous,
            on: day
        )
    }

    private func answered(
        _ answers: GoalAnswers,
        after previous: GoalRecord? = nil,
        on day: LocalDay
    ) -> GoalRecord {
        GoalRecord.saving(.answered(answers), consentedOn: monday, after: previous, on: day)
    }

    // MARK: - Saving and history

    @Test("The first answers start a period today, and earlier days have no goal")
    func firstAnswers() {
        let record = answered(answers(on: tuesday), on: tuesday)

        #expect(record.version == 1)
        #expect(record.consentedOn == monday)
        #expect(record.periods == [GoalPeriod(from: tuesday, kcal: 1650, waterMl: 1600)])
        #expect(record.period(on: tuesday, today: tuesday)?.kcal == 1650)
        #expect(record.period(on: monday, today: tuesday) == nil)
    }

    @Test("A new goal counts from today: yesterday keeps its own", .tags(.acceptance))
    func nextDay() {
        let first = answered(answers(on: monday), on: monday)
        let second = answered(answers(weightTenths: 681, on: tuesday), after: first, on: tuesday)

        #expect(second.period(on: monday, today: tuesday)?.kcal == 1650)
        #expect(second.period(on: tuesday, today: tuesday)?.kcal == 1550)
        #expect(second.periods.count == 2)
    }

    @Test("Changing twice on the same day keeps only the last goal")
    func sameDay() {
        let first = answered(answers(on: monday), on: monday)
        let second = answered(answers(weightTenths: 681, on: monday), after: first, on: monday)

        #expect(second.periods == [GoalPeriod(from: monday, kcal: 1550, waterMl: 1600)])
    }

    @Test("Going back one day by changing time zone does not lose the goal")
    func timeZoneChange() {
        let record = answered(answers(on: tuesday), on: tuesday)

        #expect(record.period(on: monday, today: monday)?.kcal == 1650)
        #expect(record.refreshed(on: monday) == nil)
    }

    @Test("Saving after going back one day replaces the period that starts tomorrow")
    func savingAfterGoingBack() {
        let first = answered(answers(on: tuesday), on: tuesday)
        let second = answered(answers(weightTenths: 681, on: monday), after: first, on: monday)

        #expect(second.periods == [GoalPeriod(from: monday, kcal: 1550, waterMl: 1600)])
    }

    @Test("Without a goal for the BMI, the period keeps only the water")
    func lowIndex() {
        let record = answered(answers(weightTenths: 470, on: monday), on: monday)

        #expect(record.periods == [GoalPeriod(from: monday, kcal: nil, waterMl: 1600)])
    }

    // MARK: - What is never kept

    @Test("The other ways out have no goal and keep no measure", .tags(.acceptance), arguments: [
        GoalRecord.Status.skipped, .tracking, .withheld
    ])
    func otherOutcomesDropTheMeasures(status: GoalRecord.Status) throws {
        let first = answered(answers(on: monday), on: monday)
        let second = GoalRecord.saving(status, consentedOn: nil, after: first, on: tuesday)
        let text = try #require(try String(bytes: JSONEncoder().encode(second), encoding: .utf8))

        #expect(second.status == status)
        #expect(second.period(on: tuesday, today: tuesday) == GoalPeriod(from: tuesday, kcal: nil, waterMl: nil))
        #expect(second.period(on: monday, today: tuesday)?.kcal == 1650)
        #expect(!text.contains("weight"))
        #expect(!text.contains("height"))
        #expect(!text.contains("age"))
    }

    @Test("Answers from someone under 18 are never kept", .tags(.acceptance))
    func underAge() {
        let record = answered(answers(age: 17, on: monday), on: monday)

        #expect(record.status == .withheld)
        #expect(record.periods == [GoalPeriod(from: monday, kcal: nil, waterMl: nil)])
    }

    @Test("Erased: no history and no consent")
    func erased() {
        #expect(GoalRecord.erased.status == .skipped)
        #expect(GoalRecord.erased.consentedOn == nil)
        #expect(GoalRecord.erased.periods.isEmpty)
        #expect(GoalRecord.erased.period(on: monday, today: monday) == nil)
    }

    // MARK: - Age

    @Test("The age grows with the years since the answer")
    func ageGrows() throws {
        let saved = answers(on: monday)
        let almost = try #require(LocalDay(year: 2027, month: 12, day: 27))
        let birthday = try #require(LocalDay(year: 2027, month: 12, day: 28))
        let past = try #require(LocalDay(year: 2020, month: 1, day: 1))

        #expect(saved.body(on: almost).age == 30)
        #expect(saved.body(on: birthday).age == 31)
        #expect(saved.body(on: past).age == 30)
        #expect(saved.body.age == 30)
    }

    @Test("From 59 to 60 the reduction ends by itself, from that day on")
    func turningSixty() throws {
        let before = try #require(LocalDay(year: 2027, month: 12, day: 27))
        let birthday = try #require(LocalDay(year: 2027, month: 12, day: 28))
        // GET (680 + 1,031.25 − 295 − 161) × 1.375 = 1,725.9; − 15% = 1,467. At 60, GET = 1,719.1.
        let record = answered(answers(age: 59, on: monday), on: monday)
        let refreshed = try #require(record.refreshed(on: birthday))

        #expect(record.refreshed(on: before) == nil)
        #expect(record.periods.last?.kcal == 1450)
        #expect(refreshed.periods == [
            GoalPeriod(from: monday, kcal: 1450, waterMl: 1600),
            GoalPeriod(from: birthday, kcal: 1700, waterMl: 1600)
        ])
        #expect(refreshed.status == record.status)
        #expect(refreshed.consentedOn == record.consentedOn)
        #expect(refreshed.refreshed(on: birthday) == nil)
        // Traveling to where it is still the day before: the goal does not go back and forth.
        #expect(refreshed.refreshed(on: before) == nil)
        #expect(refreshed.period(on: before, today: before)?.kcal == 1700)
    }

    @Test("A clock set back never changes the saved goal")
    func clockSetBack() throws {
        let past = try #require(LocalDay(year: 2020, month: 1, day: 1))

        #expect(answered(answers(on: monday), on: monday).refreshed(on: past) == nil)
    }

    @Test("Without answers there is nothing to recalculate", arguments: [
        GoalRecord.Status.skipped, .tracking, .withheld
    ])
    func nothingToRefresh(status: GoalRecord.Status) {
        let record = GoalRecord.saving(status, consentedOn: nil, after: nil, on: monday)

        #expect(record.refreshed(on: wednesday) == nil)
        #expect(GoalRecord.erased.refreshed(on: wednesday) == nil)
    }

    @Test("Answering again with the same age keeps the date it was first answered")
    func sameAgeKeepsItsDate() throws {
        let nextYear = try #require(LocalDay(year: 2028, month: 6, day: 1))
        let first = answers(on: monday)
        // The form shows 31, the age of that day, and the person does not touch it.
        let second = answers(age: 31, weightTenths: 700, after: first, on: nextYear)
        let nextBirthday = try #require(LocalDay(year: 2028, month: 12, day: 28))

        #expect(second.ageAnsweredOn == monday)
        #expect(second.body.age == 30)
        #expect(second.body(on: nextYear).age == 31)
        #expect(second.body(on: nextBirthday).age == 32)
        #expect(second.weightAnsweredOn == nextYear)
    }

    @Test("Another age starts to count again")
    func newAgeStartsAgain() {
        let second = answers(age: 40, after: answers(on: monday), on: wednesday)

        #expect(second.body.age == 40)
        #expect(second.ageAnsweredOn == wednesday)
    }

    // MARK: - File

    @Test("Every status survives encoding")
    func roundTrip() throws {
        let first = answered(answers(on: monday), on: monday)
        let records = [
            first,
            answered(answers(objective: .keep, on: tuesday), after: first, on: tuesday),
            GoalRecord.saving(.tracking, consentedOn: nil, after: first, on: tuesday),
            GoalRecord.saving(.withheld, consentedOn: monday, after: nil, on: monday),
            GoalRecord.erased
        ]

        for record in records {
            #expect(try JSONDecoder().decode(GoalRecord.self, from: JSONEncoder().encode(record)) == record)
        }
    }

    /// If this fails, iPhones that already have a file will not open it: change the version instead.
    @Test("The version 1 file keeps opening")
    func versionOneFormat() throws {
        #expect(try decode(Self.file()) == answered(answers(on: monday), on: monday))
    }

    @Test("Another version cannot be read, even with contents this one does not know", arguments: [
        #"{"version":2,"status":{"paused":{}}}"#, #"{"version":0}"#, "{}"
    ])
    func unknownVersion(text: String) {
        #expect(throws: DecodingError.self) { try decode(text) }
    }

    @Test("Measures the questionnaire would refuse cannot be read", arguments: [
        file(age: 0), file(height: 0), file(height: 231), file(weight: 299), file(weight: 3001)
    ])
    func damagedMeasures(text: String) {
        #expect(throws: DecodingError.self) { try decode(text) }
    }

    private func decode(_ text: String) throws -> GoalRecord {
        try JSONDecoder().decode(GoalRecord.self, from: Data(text.utf8))
    }

    private static func file(age: Int = 30, height: Int = 165, weight: Int = 680) -> String {
        """
        {
          "version": 1,
          "status": {"answered": {"_0": {
            "objective": "lose",
            "body": {"age": \(age), "heightCm": \(height), "weightTenths": \(weight), "sex": "female"},
            "activity": "light",
            "ageAnsweredOn": "2026-12-28",
            "weightAnsweredOn": "2026-12-28"
          }}},
          "consentedOn": "2026-12-28",
          "periods": [{"from": "2026-12-28", "kcal": 1650, "waterMl": 1600}]
        }
        """
    }
}
