import Foundation
import Testing
@testable import Core

/// The limits of each time of the day: greeting (design) and name of the meal (RN29).
@Suite("Day · Times")
struct DayTimesTests {
    private static let saoPaulo = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt

    private func calendar(_ zone: TimeZone = Self.saoPaulo) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = zone
        return calendar
    }

    private func date(_ hour: Int, _ minute: Int, _ second: Int = 0) throws -> Date {
        try #require(calendar().date(from: DateComponents(
            year: 2026, month: 12, day: 29, hour: hour, minute: minute, second: second
        )))
    }

    @Test("Bom dia from 5:00, Boa tarde from 12:00, Boa noite from 18:00", arguments: [
        (0, 0, DayGreeting.evening), (4, 59, .evening),
        (5, 0, .morning), (11, 59, .morning),
        (12, 0, .afternoon), (17, 59, .afternoon),
        (18, 0, .evening), (23, 59, .evening)
    ])
    func greeting(hour: Int, minute: Int, expected: DayGreeting) throws {
        #expect(DayGreeting(at: try date(hour, minute, 59), calendar: calendar()) == expected)
        #expect(DayGreeting(at: try date(hour, minute), calendar: calendar()) == expected)
    }

    @Test("Each meal has its time; the rest is only a meal", arguments: [
        (0, 0, MealMoment.meal), (4, 59, .meal),
        (5, 0, .breakfast), (10, 59, .breakfast),
        (11, 0, .lunch), (14, 59, .lunch),
        (15, 0, .snack), (17, 59, .snack),
        (18, 0, .dinner), (23, 59, .dinner)
    ])
    func moment(hour: Int, minute: Int, expected: MealMoment) throws {
        #expect(MealMoment(at: try date(hour, minute, 59), calendar: calendar()) == expected)
        #expect(MealMoment(at: try date(hour, minute), calendar: calendar()) == expected)
    }

    @Test("It is the time of the iPhone: the same instant is another time in another zone")
    func timeZone() throws {
        let morning = try date(9, 0)
        let tokyo = calendar(TimeZone(identifier: "Asia/Tokyo") ?? .gmt)

        #expect(DayGreeting(at: morning, calendar: calendar()) == .morning)
        #expect(DayGreeting(at: morning, calendar: tokyo) == .evening)
        #expect(MealMoment(at: morning, calendar: tokyo) == .dinner)
    }
}
