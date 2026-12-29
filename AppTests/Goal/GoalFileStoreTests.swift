import Core
import Foundation
import Testing
@testable import Prato

/// `goal.json` in a real temporary folder: backup, writing again, missing, damaged, newer, failures, deleting.
@MainActor
@Suite("Goal · Answers file")
struct GoalFileStoreTests {
    private let rig: GoalTestRig
    private let store: GoalFileStore

    init() throws {
        rig = try GoalTestRig()
        store = rig.makeStore()
    }

    private func record(_ answers: QuestionnaireAnswers = .ana) -> GoalRecord {
        let kept = GoalAnswers(
            objective: answers.objective, body: answers.body, activity: answers.activity, after: nil, on: rig.today
        )
        return .saving(.answered(kept), consentedOn: rig.today, after: nil, on: rig.today)
    }

    // MARK: Reading

    @Test("Without a file nothing was decided, and reading creates nothing")
    func missing() throws {
        #expect(try store.load() == nil)
        #expect(!FileManager.default.fileExists(atPath: rig.folder.path))
    }

    @Test("What was saved comes back the same, also in a new launch")
    func roundTrip() throws {
        try store.save(record())

        #expect(try store.load() == record())
        #expect(try rig.makeStore().load() == record())
    }

    @Test("A damaged, empty or newer file is an error, never \"not decided\", and stays as it was", arguments: [
        "", "{", "não é JSON",
        #"{"version":1}"#,
        #"{"version":2,"status":{"skipped":{}},"periods":[]}"#
    ])
    func unreadable(text: String) throws {
        try rig.putInFile(text)

        #expect(throws: GoalFileError.unreadable) { try store.load() }
        #expect(try rig.fileText() == text)
    }

    @Test("A file or folder the system does not open now (locked iPhone) is an error too", arguments: [true, false])
    func noPermission(wholeFolder: Bool) throws {
        try store.save(record())
        let locked = wholeFolder ? rig.folder : rig.file
        try FileManager.default.setAttributes([.posixPermissions: 0], ofItemAtPath: locked.path)

        #expect(throws: GoalFileError.unreadable) { try store.load() }

        try FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: locked.path)
        #expect(try store.load() == record())
    }

    // MARK: Backup and protection

    @Test("The folder is out of the backup before the first write")
    func folderIsExcludedFirst() throws {
        var excludedWhenWriting: Bool?
        let folder = rig.folder
        rig.disk.onWrite = { excludedWhenWriting = try GoalTestRig.isExcludedFromBackup(folder) }

        try store.save(record())

        #expect(excludedWhenWriting == true)
    }

    @Test("Folder and file stay out of the backup after writing again")
    func stillExcludedAfterRewriting() throws {
        // Without the mark, a folder next to it is not excluded: the check means something.
        #expect(try GoalTestRig.isExcludedFromBackup(rig.root) == false)

        for weight in [680, 670, 660] {
            try store.save(record(.ana.with(weightTenths: weight)))

            #expect(try GoalTestRig.isExcludedFromBackup(rig.folder) == true)
            #expect(try GoalTestRig.isExcludedFromBackup(rig.file) == true)
        }
    }

    @Test("Without the backup mark nothing is written")
    func excludeFails() throws {
        rig.disk.failsToExclude = true

        #expect(throws: GoalFileError.notSaved) { try store.save(record()) }

        #expect(rig.disk.writes == 0)
        #expect(!rig.fileExists)
    }

    @Test("Each write is atomic and unreadable with the iPhone locked")
    func writingOptions() {
        #expect(GoalDisk.writingOptions == [.atomic, .completeFileProtection])
    }

    // MARK: Failures

    @Test("A write that fails keeps the old answers", .tags(.acceptance))
    func writeFails() throws {
        try store.save(record())
        let before = try rig.fileText()
        rig.disk.failsToWrite = true

        #expect(throws: GoalFileError.notSaved) { try store.save(record(.ana.with(weightTenths: 700))) }

        #expect(try rig.fileText() == before)
    }

    @Test("A real failure of the disk, without room for the new file, keeps the old one")
    func readOnlyFolder() throws {
        try store.save(record())
        let before = try rig.fileText()
        try FileManager.default.setAttributes([.posixPermissions: 0o500], ofItemAtPath: rig.folder.path)
        defer { try? FileManager.default.setAttributes([.posixPermissions: 0o700], ofItemAtPath: rig.folder.path) }

        #expect(throws: GoalFileError.notSaved) { try store.save(.erased) }
        #expect(throws: GoalFileError.notErased) { try store.erase() }

        #expect(try rig.fileText() == before)
    }

    // MARK: Deleting

    @Test("Deleting leaves only \"decided\": no measure, goal, history or consent")
    func erase() throws {
        try store.save(record())

        try store.erase()

        #expect(try store.load() == .erased)
        let text = try rig.fileText()
        for trace in ["680", "165", "1650", "1600", "2026", "female", "lose", "light"] {
            #expect(!text.contains(trace), "\(trace) is still in the file")
        }
        #expect(try GoalTestRig.isExcludedFromBackup(rig.file) == true)
    }

    @Test("A damaged file can be deleted")
    func eraseDamaged() throws {
        try rig.putInFile("{")

        try store.erase()

        #expect(try store.load() == .erased)
    }

    @Test("With the disk full, deleting removes the file")
    func eraseWithoutRoom() throws {
        try store.save(record())
        rig.disk.failsToWrite = true

        try store.erase()

        #expect(!rig.fileExists)
        #expect(try store.load() == nil)
    }

    @Test("Only when neither works the old answers are still there, and it says so")
    func eraseFails() throws {
        try store.save(record())
        rig.disk.failsToWrite = true
        rig.disk.failsToRemove = true

        #expect(throws: GoalFileError.notErased) { try store.erase() }

        #expect(try store.load() == record())
    }

    @Test("Nothing to delete is not a failure, even with the disk full")
    func eraseNothing() throws {
        rig.disk.failsToWrite = true

        try store.erase()

        #expect(try store.load() == nil)
    }
}
