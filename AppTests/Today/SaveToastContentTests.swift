import Core
import DesignSystem
import Foundation
import Testing
@testable import Prato

/// What the toast shows in each phase (design "Fases do toast" and "Estados").
@Suite("Save toast content")
struct SaveToastContentTests {
    private static let countdown = UndoCountdown(startedAt: Date(timeIntervalSinceReferenceDate: 0))

    /// Phase → title, detail, "Desfazer", "Ajustes".
    struct Row: Sendable {
        let phase: SaveToastPhase
        let title: String
        let detail: String?
        let undo: Bool
        let settings: Bool
    }

    static let rows: [Row] = [
        Row(phase: .waitingForPermission(duration: 5), title: "today.saved", detail: "today.health.asking",
            undo: true, settings: false),
        Row(phase: .counting(countdown, detail: .none), title: "today.saved", detail: nil, undo: true, settings: false),
        Row(phase: .counting(countdown, detail: .healthOff), title: "today.savedLocalOnly", detail: "today.healthOff",
            undo: true, settings: true),
        Row(phase: .counting(countdown, detail: .localOnly), title: "today.savedLocalOnly", detail: nil,
            undo: true, settings: false),
        Row(phase: .healthOffSettings, title: "today.savedLocalOnly", detail: "today.healthOff",
            undo: false, settings: true),
        Row(phase: .writing, title: "today.saved", detail: nil, undo: false, settings: false),
        Row(phase: .inHealth, title: "today.health.saved", detail: nil, undo: false, settings: false),
        Row(phase: .writeFailed, title: "today.savedLocalOnly", detail: "today.healthWriteFailed",
            undo: false, settings: false)
    ]

    @Test("Texts and actions of each phase", arguments: rows)
    func content(row: Row) {
        let content = SaveToastContent(phase: row.phase)

        #expect(content.titleKey == row.title)
        #expect(content.detailKey == row.detail)
        #expect(content.showsUndo == row.undo)
        #expect(content.showsSettings == row.settings)
        #expect(row.phase.allowsUndo == row.undo)
    }

    @Test("The ring waits, counts, then becomes the heart; failure is never only color")
    func leading() {
        #expect(SaveToastContent(phase: .waitingForPermission(duration: 5)).leading == .waiting(duration: 5))
        let counting = SaveToastContent(phase: .counting(Self.countdown, detail: .none))
        #expect(counting.leading == .countdown(Self.countdown))
        let writing = SaveToastContent(phase: .writing)
        #expect(writing.leading == .symbol(name: "heart", tint: .textSecondary, effect: .pulse))
        let inHealth = SaveToastContent(phase: .inHealth)
        #expect(inHealth.leading == .symbol(name: "heart.fill", tint: .healthHeart, effect: .bounce))
        #expect(
            SaveToastContent(phase: .writeFailed).leading
                == .symbol(name: "arrow.clockwise.heart", tint: .warning, effect: .none)
        )
    }
}
