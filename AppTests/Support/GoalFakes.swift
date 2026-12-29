import Core
import Foundation
import Testing
@testable import Prato

/// What goes wrong in the disk, and what was written.
@MainActor
final class GoalDiskFaults {
    struct Failure: Error {}

    var failsToExclude = false
    var failsToWrite = false
    var failsToRemove = false
    /// Runs right before each write, with the folder already prepared.
    var onWrite: (() throws -> Void)?
    fileprivate(set) var writes = 0

    /// The real disk, unless told to fail.
    func makeDisk() -> GoalDisk {
        let live = GoalDisk.live
        return GoalDisk(
            excludeFromBackup: { url in
                if self.failsToExclude { throw Failure() }
                try live.excludeFromBackup(url)
            },
            write: { data, url in
                try self.onWrite?()
                if self.failsToWrite { throw Failure() }
                self.writes += 1
                try live.write(data, url)
            },
            remove: { url in
                if self.failsToRemove { throw Failure() }
                try live.remove(url)
            }
        )
    }
}

/// The time zone of the iPhone, which changes when the person travels.
@MainActor
final class GoalTimeZone {
    var current = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt
}

/// The answers file in a real temporary folder, with a disk that can fail at each step, and a test clock.
@MainActor
final class GoalTestRig {
    /// Stands for Application Support: the store creates its own folder inside.
    let root: URL
    let folder: URL
    /// Sunday, 27 Dec 2026, 12:47 in São Paulo.
    let clock = TestClock(Date(timeIntervalSince1970: 1_798_386_420))
    let zone = GoalTimeZone()
    let disk = GoalDiskFaults()

    init() throws {
        root = FileManager.default.temporaryDirectory
            .appendingPathComponent("prato-goal-\(UUID().uuidString)", isDirectory: true)
        folder = root.appendingPathComponent("Goal", isDirectory: true)
        try FileManager.default.createDirectory(at: root, withIntermediateDirectories: true)
    }

    deinit {
        try? FileManager.default.removeItem(at: root)
    }

    var file: URL { folder.appendingPathComponent("goal.json") }
    var fileExists: Bool { FileManager.default.fileExists(atPath: file.path) }
    var today: LocalDay { LocalDay(clock.now, in: zone.current) }

    func makeStore() -> GoalFileStore {
        GoalFileStore(folder: folder, disk: disk.makeDisk())
    }

    /// A new book, as in a new launch.
    func makeBook() -> GoalBook {
        GoalBook(
            store: makeStore(),
            now: { [clock] in clock.now },
            timeZone: { [zone] in zone.current }
        )
    }

    /// Whatever was in the file, exactly as given.
    func putInFile(_ text: String) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try Data(text.utf8).write(to: file)
    }

    func fileText() throws -> String {
        try String(contentsOf: file, encoding: .utf8)
    }

    /// Reads the attribute from the disk, not from a cached URL.
    static func isExcludedFromBackup(_ url: URL) throws -> Bool? {
        try URL(fileURLWithPath: url.path).resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup
    }

    func days(_ count: Int) {
        clock.advance(by: Double(count) * 86_400)
    }
}

extension QuestionnaireAnswers {
    /// The first example of the PRD: 1.650 kcal and 1,6 L.
    static let ana = Self(
        objective: .lose,
        body: BodyMeasures(age: 30, heightCm: 165, weightTenths: 680, sex: .female),
        activity: .light
    )

    func with(age: Int) -> Self {
        var copy = self
        copy.body.age = age
        return copy
    }

    func with(weightTenths: Int) -> Self {
        var copy = self
        copy.body.weightTenths = weightTenths
        return copy
    }
}
