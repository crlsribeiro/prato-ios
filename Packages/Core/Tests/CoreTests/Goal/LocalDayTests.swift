import Foundation
import Testing
@testable import Core

@Suite("LocalDay")
struct LocalDayTests {
    @Test("The same instant is another day in another time zone")
    func timeZoneDecidesTheDay() throws {
        // 2026-12-29 01:30 UTC
        let instant = Date(timeIntervalSince1970: 1_798_507_800)
        let saoPaulo = try #require(TimeZone(secondsFromGMT: -3 * 3600))
        let tokyo = try #require(TimeZone(secondsFromGMT: 9 * 3600))

        #expect(LocalDay(instant, in: saoPaulo) == LocalDay(year: 2026, month: 12, day: 28))
        #expect(LocalDay(instant, in: tokyo) == LocalDay(year: 2026, month: 12, day: 29))
    }

    @Test("The start of the day, also when midnight does not exist", arguments: [
        ("America/Sao_Paulo", LocalDay(year: 2026, month: 12, day: 29), 1_798_513_200.0),
        // Clocks went from 0:00 to 1:00.
        ("America/Sao_Paulo", LocalDay(year: 2018, month: 11, day: 4), 1_541_300_400),
        ("Asia/Tokyo", LocalDay(year: 2026, month: 12, day: 29), 1_798_470_000)
    ])
    func start(zone: String, day: LocalDay?, expected: Double) throws {
        let day = try #require(day)
        let zone = try #require(TimeZone(identifier: zone))
        let start = try #require(day.start(in: zone))

        #expect(start.timeIntervalSince1970 == expected)
        #expect(LocalDay(start, in: zone) == day)
    }

    @Test("Days are compared by year, then month, then day")
    func order() throws {
        let days = try [
            #require(LocalDay(year: 2025, month: 12, day: 31)),
            #require(LocalDay(year: 2026, month: 1, day: 30)),
            #require(LocalDay(year: 2026, month: 2, day: 1)),
            #require(LocalDay(year: 2026, month: 2, day: 2))
        ]

        #expect(days.reversed().sorted() == days)
    }

    @Test("A day that does not exist is refused", arguments: [
        [2026, 0, 1], [2026, 13, 1], [2026, 1, 0], [2026, 1, 32], [2026, 4, 31],
        [2026, 2, 29], [2100, 2, 29], [0, 1, 1], [10000, 1, 1]
    ])
    func impossibleDays(parts: [Int]) {
        #expect(LocalDay(year: parts[0], month: parts[1], day: parts[2]) == nil)
    }

    @Test("February 29 exists only in leap years")
    func leapYears() {
        #expect(LocalDay(year: 2024, month: 2, day: 29) != nil)
        #expect(LocalDay(year: 2000, month: 2, day: 29) != nil)
    }

    @Test("It is stored as text")
    func storedAsText() throws {
        let day = try #require(LocalDay(year: 2026, month: 3, day: 5))

        let data = try JSONEncoder().encode([day])

        #expect(String(bytes: data, encoding: .utf8) == #"["2026-03-05"]"#)
        #expect(try JSONDecoder().decode([LocalDay].self, from: data) == [day])
    }

    @Test("Text that is not a day cannot be read", arguments: [
        "", "2026-02-30", "2026-12", "2026-12-28-01", "28/12/2026", "2026-aa-01", "2026-1-5", "+026-01-05"
    ])
    func unreadableText(text: String) throws {
        let data = try JSONEncoder().encode([text])

        #expect(throws: DecodingError.self) {
            try JSONDecoder().decode([LocalDay].self, from: data)
        }
    }

    struct Span: Sendable {
        let start: LocalDay?
        let end: LocalDay?
        let years: Int
    }

    @Test("Full years since a day; a clock set back counts zero", arguments: [
        Span(start: LocalDay(year: 2026, month: 12, day: 28), end: LocalDay(year: 2026, month: 12, day: 28), years: 0),
        Span(start: LocalDay(year: 2026, month: 12, day: 28), end: LocalDay(year: 2027, month: 12, day: 27), years: 0),
        Span(start: LocalDay(year: 2026, month: 12, day: 28), end: LocalDay(year: 2027, month: 12, day: 28), years: 1),
        Span(start: LocalDay(year: 2026, month: 12, day: 28), end: LocalDay(year: 2029, month: 1, day: 1), years: 2),
        Span(start: LocalDay(year: 2026, month: 12, day: 28), end: LocalDay(year: 2020, month: 1, day: 1), years: 0),
        // From February 29, the year is complete on March 1, or on the 29th of the next leap year.
        Span(start: LocalDay(year: 2028, month: 2, day: 29), end: LocalDay(year: 2029, month: 2, day: 28), years: 0),
        Span(start: LocalDay(year: 2028, month: 2, day: 29), end: LocalDay(year: 2029, month: 3, day: 1), years: 1),
        Span(start: LocalDay(year: 2028, month: 2, day: 29), end: LocalDay(year: 2032, month: 2, day: 29), years: 4)
    ])
    func fullYears(span: Span) throws {
        let start = try #require(span.start)
        let end = try #require(span.end)

        #expect(end.fullYears(since: start) == span.years)
    }
}
