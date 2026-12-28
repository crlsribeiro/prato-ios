import Foundation
import Testing
@testable import Core

@Suite("NamedSpeechPolicy")
struct NamedSpeechPolicyTests {
    private func calendar(_ timeZone: String) throws -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(identifier: timeZone))
        return calendar
    }

    private func date(_ day: Int, _ hour: Int, _ minute: Int, in calendar: Calendar) throws -> Date {
        try #require(calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute)))
    }

    @Test("Nothing spoken yet: it is the first one (RN6)")
    func neverSpoken() throws {
        let saoPaulo = try calendar("America/Sao_Paulo")

        #expect(NamedSpeechPolicy.isFirst(lastSpokenAt: nil, now: Date(), calendar: saoPaulo))
    }

    @Test("The second result of the same day is not the first")
    func sameDay() throws {
        let saoPaulo = try calendar("America/Sao_Paulo")
        let lunch = try date(27, 0, 1, in: saoPaulo)
        let dinner = try date(27, 23, 59, in: saoPaulo)

        #expect(!NamedSpeechPolicy.isFirst(lastSpokenAt: lunch, now: dinner, calendar: saoPaulo))
    }

    @Test("23:59 and 00:01 are different days")
    func midnight() throws {
        let saoPaulo = try calendar("America/Sao_Paulo")
        let late = try date(27, 23, 59, in: saoPaulo)
        let early = try date(28, 0, 1, in: saoPaulo)

        #expect(NamedSpeechPolicy.isFirst(lastSpokenAt: late, now: early, calendar: saoPaulo))
    }

    @Test("The day is the one of the current time zone")
    func timeZoneChange() throws {
        let saoPaulo = try calendar("America/Sao_Paulo")
        let tokyo = try calendar("Asia/Tokyo")
        // 08:00 and 13:00 in São Paulo are 20:00 of the same day and 01:00 of the next one in Tokyo.
        let morning = try date(27, 8, 0, in: saoPaulo)
        let lunch = try date(27, 13, 0, in: saoPaulo)

        #expect(!NamedSpeechPolicy.isFirst(lastSpokenAt: morning, now: lunch, calendar: saoPaulo))
        #expect(NamedSpeechPolicy.isFirst(lastSpokenAt: morning, now: lunch, calendar: tokyo))
    }
}
