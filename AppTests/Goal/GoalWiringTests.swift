import Core
import Foundation
import Testing
@testable import Prato

/// The `dailyGoal` flag: without it nothing reads or creates the file (RN40).
@MainActor
@Suite("Goal · Wiring")
struct GoalWiringTests {
    @Test("Flag desligada: sem meta, e nada é lido nem criado", .tags(.acceptance))
    func flagOff() throws {
        let rig = try GoalTestRig()

        #expect(AppComposition.makeGoalBook(enabled: false, store: rig.makeStore()) == nil)
        #expect(SettingsInfo(catalogVersion: "TACO").goal == nil)
        #expect(!FileManager.default.fileExists(atPath: rig.folder.path))
    }

    @Test("Flag desligada depois de usada: esconde, não apaga")
    func flagOffKeepsTheFile() throws {
        let rig = try GoalTestRig()
        try rig.makeBook().save(.answered(.ana))
        let before = try rig.fileText()

        #expect(AppComposition.makeGoalBook(enabled: false, store: rig.makeStore()) == nil)

        #expect(try rig.fileText() == before)
    }

    @Test("Flag on: the book opens what is on this iPhone, and opening writes nothing")
    func flagOn() throws {
        let rig = try GoalTestRig()

        #expect(AppComposition.makeGoalBook(enabled: true, store: rig.makeStore())?.state == .undecided)
        #expect(rig.disk.writes == 0)
    }

    @Test("The file lives in Application Support/Goal")
    func folder() {
        let folder = GoalFileStore.defaultFolder

        #expect(folder.lastPathComponent == "Goal")
        #expect(folder.deletingLastPathComponent().path == URL.applicationSupportDirectory.path)
    }
}
