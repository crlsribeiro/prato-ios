import Core
import Foundation
import Testing
@testable import Prato

/// Nothing about the body or the goal leaves the file: no log, no `UserDefaults`, no Diagnostics (RN35).
@MainActor
@Suite("Goal · Privacy")
struct GoalPrivacyTests {
    private static let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
    /// The second one arrives with the screens.
    private static let folders = [
        "App/Sources/Services/Goal", "App/Sources/Features/Goal", "Packages/Core/Sources/Core/Goal"
    ]

    @Test("The goal folders never write to a log")
    func noLogs() throws {
        var checked = 0
        for folder in Self.folders.map(Self.sources.appendingPathComponent) {
            let files = FileManager.default.enumerator(at: folder, includingPropertiesForKeys: nil)
            for case let file as URL in files ?? .init() where file.pathExtension == "swift" {
                checked += 1
                let code = try String(contentsOf: file, encoding: .utf8)
                for forbidden in ["OSLog", "Logger", "os_log", "NSLog", "print(", "dump("] {
                    #expect(!code.contains(forbidden), "\(file.lastPathComponent) uses \(forbidden)")
                }
            }
        }
        #expect(checked >= 10)
    }

    @Test("From answering to deleting, UserDefaults only gets the three counters")
    func onlyCounters() throws {
        let suite = "prato-goal-privacy-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let counters = GoalCounters(defaults: defaults)
        let rig = try GoalTestRig()
        let book = rig.makeBook()

        counters.record(.seen)
        try book.save(.answered(.ana))
        counters.record(.completed)
        rig.days(2 * 366)
        book.refresh()
        try book.save(.withheld)
        try book.save(.tracking)
        try book.save(.skipped)
        counters.record(.skipped)
        try book.erase()

        let allowed = Set(GoalCounters.Event.allCases.map(\.entry))
        #expect(allowed == ["goal.counters.seen", "goal.counters.completed", "goal.counters.skipped"])
        #expect(Set((defaults.persistentDomain(forName: suite) ?? [:]).keys) == allowed)
        let app = UserDefaults.standard.persistentDomain(forName: Bundle.main.bundleIdentifier ?? "") ?? [:]
        #expect(Set(app.keys.filter { $0.hasPrefix("goal") }).isSubset(of: allowed))
    }

    @Test("An error says what failed, never what was in the file")
    func errorsHaveNoContent() throws {
        let rig = try GoalTestRig()
        try rig.putInFile(#"{"version":1,"status":{"answered":{"_0":{"weight":"SEGREDO"}}}}"#)

        do {
            _ = try rig.makeStore().load()
            Issue.record("It should not be readable")
        } catch {
            #expect(!String(reflecting: error).contains("SEGREDO"))
            #expect(error as? GoalFileError == .unreadable)
        }
    }

    @Test("Each counter counts its own event")
    func counters() {
        let counters = GoalCounters(defaults: TestDefaults.make())

        counters.record(.seen)
        counters.record(.seen)
        counters.record(.skipped)

        #expect(GoalCounters.Event.allCases.map(counters.count) == [2, 0, 1])
    }
}
