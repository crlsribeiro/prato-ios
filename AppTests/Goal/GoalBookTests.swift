import Core
import Foundation
import Testing
@testable import Prato

/// What the app knows about the goal, in each state, over the real file.
@MainActor
@Suite("Goal · Book")
struct GoalBookTests {
    private let rig: GoalTestRig

    init() throws {
        rig = try GoalTestRig()
    }

    private func decidedRecord(_ book: GoalBook) throws -> GoalRecord {
        guard case let .decided(record) = book.state else {
            Issue.record("Not decided: \(book.state)")
            throw GoalFileError.unreadable
        }
        return record
    }

    // MARK: States

    @Test("First launch: undecided, so the questionnaire shows")
    func undecided() {
        let book = rig.makeBook()

        #expect(book.state == .undecided)
        #expect(book.needsQuestionnaire)
        #expect(!book.holdsAnswers)
        #expect(book.savedAnswers == nil)
        #expect(book.targets(on: rig.clock.now) == nil)
    }

    @Test("Skipping or only tracking decides, without goal or consent, and lasts", arguments: [
        (QuestionnaireOutcome.skipped, GoalRecord.Status.skipped, false),
        (.tracking, .tracking, true)
    ])
    func withoutGoal(outcome: QuestionnaireOutcome, status: GoalRecord.Status, holds: Bool) throws {
        try rig.makeBook().save(outcome)

        let book = rig.makeBook()
        let record = try decidedRecord(book)
        #expect(record.status == status)
        #expect(record.consentedOn == nil)
        #expect(!book.needsQuestionnaire)
        #expect(book.holdsAnswers == holds)
        #expect(book.targets(on: rig.clock.now)?.kcal == nil)
    }

    @Test("Under 18 or by health: keeps the consent and no measure")
    func withheld() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))

        try book.save(.withheld)

        #expect(try decidedRecord(book).status == .withheld)
        #expect(try decidedRecord(book).consentedOn == rig.today)
        #expect(book.savedAnswers == nil)
        #expect(book.holdsAnswers)
        #expect(try !rig.fileText().contains("680"))
    }

    @Test("Answered: the goal of today, in this launch and in the next one")
    func answered() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))

        for book in [book, rig.makeBook()] {
            #expect(book.savedAnswers == .ana)
            #expect(book.targets(on: rig.clock.now) == GoalPeriod(from: rig.today, kcal: 1650, waterMl: 1600))
            #expect(!book.needsQuestionnaire)
            #expect(book.holdsAnswers)
        }
    }

    // MARK: Unreadable

    @Test("Unreadable: no questionnaire, nothing written, and the next return tries again")
    func unreadableThenBack() throws {
        try rig.makeBook().save(.answered(.ana))
        let before = try rig.fileText()
        let writes = rig.disk.writes
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: rig.file.path)

        let book = rig.makeBook()
        #expect(book.state == .unreadable)
        #expect(!book.needsQuestionnaire)
        #expect(book.targets(on: rig.clock.now) == nil)
        // It may have answers: deleting the account must not ignore them.
        #expect(book.holdsAnswers)
        book.refresh()
        #expect(book.state == .unreadable)
        #expect(rig.disk.writes == writes)

        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: rig.file.path)
        book.refresh()
        #expect(book.savedAnswers == .ana)
        #expect(try rig.fileText() == before)
    }

    @Test("A damaged file is never written over by itself; answering again or deleting is a choice")
    func damaged() throws {
        try rig.putInFile("{")
        let book = rig.makeBook()
        book.refresh()
        #expect(book.state == .unreadable)
        #expect(try rig.fileText() == "{")

        try book.save(.answered(.ana))
        #expect(book.savedAnswers == .ana)

        try rig.putInFile("{")
        let another = rig.makeBook()
        try another.erase()
        #expect(another.state == .decided(.erased))
        #expect(!another.holdsAnswers)
    }

    @Test("Saving after the file became readable keeps the history of the past days")
    func saveKeepsHistory() throws {
        try rig.makeBook().save(.answered(.ana))
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: rig.file.path)
        let book = rig.makeBook()
        try FileManager.default.setAttributes([.posixPermissions: 0o600], ofItemAtPath: rig.file.path)
        rig.days(3)

        try book.save(.answered(.ana.with(weightTenths: 900)))

        #expect(try decidedRecord(book).periods.count == 2)
    }

    // MARK: Failures

    @Test("Not saved: the old answers are still the ones in use", .tags(.acceptance))
    func saveFails() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))
        rig.disk.failsToWrite = true

        #expect(throws: GoalFileError.notSaved) { try book.save(.answered(.ana.with(weightTenths: 900))) }

        #expect(book.savedAnswers == .ana)
    }

    @Test("First time not saved: going on without a goal lasts only until the app closes")
    func continueWithoutSaving() throws {
        let book = rig.makeBook()
        rig.disk.failsToWrite = true
        #expect(throws: GoalFileError.notSaved) { try book.save(.answered(.ana)) }
        #expect(book.state == .undecided)
        #expect(book.needsQuestionnaire)

        book.dismissQuestionnaire()

        #expect(!book.needsQuestionnaire)
        #expect(rig.makeBook().needsQuestionnaire)
    }

    // MARK: Deleting

    @Test("Deleting: no answers or goal, and the questionnaire does not come back", .tags(.acceptance))
    func erase() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))

        try book.erase()

        for book in [book, rig.makeBook()] {
            #expect(book.state == .decided(.erased))
            #expect(book.savedAnswers == nil)
            #expect(book.targets(on: rig.clock.now) == nil)
            #expect(!book.needsQuestionnaire)
            #expect(!book.holdsAnswers)
        }
    }

    @Test("With the disk full, the questionnaire comes back once, in the next launch")
    func eraseWithoutRoom() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))
        rig.disk.failsToWrite = true

        try book.erase()

        #expect(!book.needsQuestionnaire)
        #expect(!rig.fileExists)
        #expect(rig.makeBook().needsQuestionnaire)
    }

    @Test("Not deleted: everything as before")
    func eraseFails() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))
        rig.disk.failsToWrite = true
        rig.disk.failsToRemove = true

        #expect(throws: GoalFileError.notErased) { try book.erase() }

        #expect(book.savedAnswers == .ana)
        #expect(book.holdsAnswers)
    }

    @Test("After deleting, the consent is asked again: the old one is not reused")
    func consentAfterErasing() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))
        let first = rig.today
        rig.days(10)
        try book.save(.answered(.ana.with(weightTenths: 670)))
        #expect(try decidedRecord(book).consentedOn == first)

        try book.erase()
        try book.save(.answered(.ana))

        #expect(try decidedRecord(book).consentedOn == rig.today)
    }

    // MARK: Days

    @Test("A new goal counts from today on; past days keep theirs", .tags(.acceptance))
    func history() throws {
        let book = rig.makeBook()
        let firstDay = rig.clock.now
        try book.save(.answered(.ana))
        rig.days(5)

        try book.save(.answered(.ana.with(weightTenths: 900)))

        #expect(book.targets(on: firstDay)?.kcal == 1650)
        #expect(book.targets(on: firstDay.addingTimeInterval(-86_400)) == nil)
        #expect(book.targets(on: rig.clock.now)?.kcal != 1650)
    }

    @Test("Two birthdays later the age and the goal move by themselves, on launch and on return")
    func birthdays() throws {
        let running = rig.makeBook()
        try running.save(.answered(.ana))
        let writes = rig.disk.writes

        rig.days(366)
        running.refresh()
        #expect(running.savedAnswers?.body.age == 31)
        #expect(running.targets(on: rig.clock.now)?.kcal == 1650)
        #expect(rig.disk.writes == writes, "The goal did not change, so nothing is written")

        rig.days(366)
        running.refresh()
        #expect(running.savedAnswers?.body.age == 32)
        #expect(running.targets(on: rig.clock.now)?.kcal == 1600)
        #expect(rig.disk.writes == writes + 1)
        #expect(rig.makeBook().targets(on: rig.clock.now)?.kcal == 1600)
        #expect(rig.disk.writes == writes + 1)
    }

    @Test("The goal moved but was not saved: the old one stays, and the next return tries again")
    func birthdayNotSaved() throws {
        let book = rig.makeBook()
        try book.save(.answered(.ana))
        rig.days(2 * 366)
        rig.disk.failsToWrite = true

        book.refresh()
        #expect(book.targets(on: rig.clock.now)?.kcal == 1650)

        rig.disk.failsToWrite = false
        book.refresh()
        #expect(book.targets(on: rig.clock.now)?.kcal == 1600)
    }

    @Test("Travelling: the day follows the time zone of the iPhone")
    func timeZone() throws {
        let book = rig.makeBook()
        rig.zone.current = TimeZone(identifier: "Pacific/Auckland") ?? .gmt

        try book.save(.answered(.ana))
        #expect(book.targets(on: rig.clock.now)?.from == LocalDay(year: 2026, month: 12, day: 28))

        // Back home it is still the day before, and the goal of today is not lost.
        rig.zone.current = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
        #expect(book.targets(on: rig.clock.now)?.kcal == 1650)
    }
}
