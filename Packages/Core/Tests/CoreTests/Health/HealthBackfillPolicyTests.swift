import Foundation
import Testing
@testable import Core

private let allNutrients = Set(HealthNutrient.allCases)

@Suite("HealthBackfillPolicy (RN16, slice 2c)")
struct HealthBackfillPolicyTests {
    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        return calendar
    }()

    /// Saturday, 2026-12-12 at 12:47 in São Paulo (15:47 UTC).
    private let now = Date(timeIntervalSince1970: 1_797_090_420)

    // MARK: Transition

    @Test("Only denied → some write access completes the week", arguments: [
        (HealthAccess?.some(.denied), HealthAccess.authorized(allNutrients), true),
        (.denied, .authorized([.energy, .fat]), true),
        (nil, .authorized(allNutrients), false),
        (.notDetermined, .authorized(allNutrients), false),
        (.authorized([.energy]), .authorized(allNutrients), false),
        (.authorized(allNutrients), .authorized(allNutrients), false),
        (.unavailable, .authorized(allNutrients), false),
        (.denied, .denied, false),
        (.denied, .notDetermined, false),
        (.denied, .unavailable, false),
        (nil, .denied, false)
    ])
    func transition(lastKnown: HealthAccess?, current: HealthAccess, expected: Bool) {
        #expect(HealthBackfillPolicy.shouldBackfill(lastKnown: lastKnown, current: current) == expected)
    }

    // MARK: Candidates

    @Test(
        "Turning Apple Health on completes the week: 5 meals in the last 7 days, 2 older ones left out",
        .tags(.acceptance)
    )
    func fiveOfSeven() {
        let recent = [0, 1, 2, 4, 6].map { meal(daysAgo: $0) }
        let older = [7, 12].map { meal(daysAgo: $0) }

        let candidates = HealthBackfillPolicy.candidates(skipped: older + recent.reversed(), now: now, calendar: calendar)

        #expect(candidates.map(\.id) == recent.reversed().map(\.id))
    }

    @Test("Nothing skipped in the last 7 days gives nothing to complete")
    func emptyWeek() {
        let candidates = HealthBackfillPolicy.candidates(skipped: [meal(daysAgo: 8)], now: now, calendar: calendar)

        #expect(candidates.isEmpty)
    }

    @Test("The week starts at local midnight 6 days before today (7 calendar days)")
    func midnightEdge() throws {
        let start = HealthBackfillPolicy.windowStart(now: now, calendar: calendar)
        let expected = try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: 6)))
        let atMidnight = meal(at: expected)
        let justBefore = meal(at: expected.addingTimeInterval(-1))

        let candidates = HealthBackfillPolicy.candidates(skipped: [justBefore, atMidnight], now: now, calendar: calendar)

        #expect(start == expected)
        #expect(candidates.map(\.id) == [atMidnight.id])
    }

    @Test("The edge follows the local time zone, not UTC")
    func localTimeZone() throws {
        // 2026-12-06 at 01:30 UTC is still 2026-12-05 at 22:30 in São Paulo: outside the week.
        let lateEvening = try #require(
            Calendar(identifier: .gregorian).date(
                from: DateComponents(timeZone: .gmt, year: 2026, month: 12, day: 6, hour: 1, minute: 30)
            )
        )

        #expect(HealthBackfillPolicy.candidates(skipped: [meal(at: lateEvening)], now: now, calendar: calendar).isEmpty)
    }

    // MARK: Stored access

    @Test("The last known access round-trips through its stored value", arguments: [
        HealthAccess.unavailable, .notDetermined, .denied, .authorized(allNutrients), .authorized([.protein, .carbs])
    ])
    func storedValueRoundTrip(access: HealthAccess) {
        #expect(HealthAccess(storedValue: access.storedValue) == access)
    }

    @Test("Stored values are stable", arguments: [
        (HealthAccess.denied, "denied"),
        (.notDetermined, "notDetermined"),
        (.unavailable, "unavailable"),
        (.authorized([.fat, .energy]), "authorized:energy,fat")
    ])
    func storedValueIsStable(access: HealthAccess, stored: String) {
        #expect(access.storedValue == stored)
    }

    @Test("Nothing stored or an unknown value reads as no known access", arguments: [
        nil, "", "on", "authorized:", "authorized:sugar"
    ])
    func unknownStoredValue(stored: String?) {
        #expect(HealthAccess(storedValue: stored) == nil)
    }

    private func meal(daysAgo days: Int) -> MealRecord {
        meal(at: calendar.date(byAdding: .day, value: -days, to: now) ?? now)
    }

    private func meal(at date: Date) -> MealRecord {
        MealRecord(
            id: UUID(),
            takenAt: date,
            confidence: .weighed,
            weighedGrams: 482,
            kcal: 640,
            kcalLow: 544,
            kcalHigh: 736,
            protein: 38,
            carbs: 72,
            fat: 21,
            items: [],
            catalogVersion: "v1"
        )
    }
}
