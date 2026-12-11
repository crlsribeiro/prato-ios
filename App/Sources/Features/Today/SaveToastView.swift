import DesignSystem
import SwiftUI

/// The save toast of the day list for a phase: texts from the String Catalog,
/// ring or heart on the left and "Desfazer" / "Ajustes" on the right.
struct SaveToastView: View {
    let phase: SaveToastPhase
    let onUndo: () -> Void
    let onOpenSettings: () -> Void
    let onTap: () -> Void

    var body: some View {
        let content = SaveToastContent(phase: phase)
        UndoToast(
            message: Text(LocalizedStringKey(content.titleKey)),
            detail: content.detailKey.map { Text(LocalizedStringKey($0)) },
            leading: content.leading,
            actions: actions(for: content)
        )
        .contentShape(Rectangle())
        .onTapGesture(perform: onTap)
        .accessibilityAction(.escape, onTap)
    }

    private func actions(for content: SaveToastContent) -> [ToastAction] {
        var actions: [ToastAction] = []
        if content.showsSettings {
            actions.append(ToastAction("today.settingsLink", handler: onOpenSettings))
        }
        if content.showsUndo {
            actions.append(ToastAction("today.undo", handler: onUndo))
        }
        return actions
    }
}

/// VoiceOver announcements of the toast (design, accessibility): the undo time when the
/// countdown starts, and "Refeição gravada no Apple Saúde." with low priority.
enum SaveToastAnnouncer {
    static func announce(_ phase: SaveToastPhase?) {
        switch phase {
        case let .counting(countdown, _):
            let seconds = Int(countdown.duration)
            post(String(localized: "today.a11y.undoAvailable \(seconds)"), lowPriority: false)
        case .inHealth:
            post(String(localized: "today.a11y.healthSaved"), lowPriority: true)
        default:
            break
        }
    }

    private static func post(_ text: String, lowPriority: Bool) {
        var announcement = AttributedString(text)
        announcement.accessibilitySpeechAnnouncementPriority = lowPriority ? .low : .high
        AccessibilityNotification.Announcement(announcement).post()
    }
}

#if DEBUG
#Preview("Save toast phases (pt-BR)") {
    let countdown = UndoCountdown(startedAt: .now)
    ScrollView {
        VStack(spacing: 16) {
            SaveToastPreviewRow(phase: .waitingForPermission(duration: 5))
            SaveToastPreviewRow(phase: .counting(countdown, detail: .none))
            SaveToastPreviewRow(phase: .counting(countdown, detail: .healthOff))
            SaveToastPreviewRow(phase: .writing)
            SaveToastPreviewRow(phase: .inHealth)
            SaveToastPreviewRow(phase: .writeFailed)
            SaveToastPreviewRow(phase: .deletedHealthKept)
        }
        .padding(20)
    }
    .background(PratoColor.background)
    .environment(\.locale, Locale(identifier: "pt-BR"))
    .preferredColorScheme(.dark)
}

/// Preview row: the buttons do nothing on purpose (a preview has no view model).
private struct SaveToastPreviewRow: View {
    let phase: SaveToastPhase

    var body: some View {
        SaveToastView(phase: phase, onUndo: Self.noAction, onOpenSettings: Self.noAction, onTap: Self.noAction)
    }

    private static func noAction() {
        // Intentionally empty: previews only show the layout.
    }
}
#endif
