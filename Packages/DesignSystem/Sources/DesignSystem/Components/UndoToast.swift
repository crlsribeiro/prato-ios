#if canImport(SwiftUI)
import SwiftUI

/// Glass toast with a circular countdown and an undo button ("Refeição salva." · Desfazer).
/// The toast only draws the time left; whoever shows it decides when to hide it.
public struct UndoToast: View {
    private let message: Text
    private let detail: Text?
    private let undoTitleKey: LocalizedStringKey
    private let countdown: UndoCountdown
    private let onUndo: () -> Void

    public init(
        message: Text,
        detail: Text? = nil,
        undoTitleKey: LocalizedStringKey,
        countdown: UndoCountdown,
        onUndo: @escaping () -> Void
    ) {
        self.message = message
        self.detail = detail
        self.undoTitleKey = undoTitleKey
        self.countdown = countdown
        self.onUndo = onUndo
    }

    public var body: some View {
        HStack(spacing: 12) {
            CountdownCircle(countdown: countdown)

            VStack(alignment: .leading, spacing: 2) {
                message
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PratoColor.textPrimary)
                if let detail {
                    detail
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)

            Button(action: onUndo) {
                Text(undoTitleKey, bundle: .main)
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .contain)
    }
}

/// Ring that empties as time runs out, with the seconds left inside.
/// With Reduce Motion it updates once per second instead of continuously.
private struct CountdownCircle: View {
    let countdown: UndoCountdown

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var diameter = 28.0

    var body: some View {
        TimelineView(.animation(minimumInterval: reduceMotion ? 1 : nil)) { context in
            ZStack {
                Circle()
                    .stroke(PratoColor.textSecondary.opacity(0.3), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: countdown.progress(at: context.date))
                    .stroke(PratoColor.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Text(verbatim: "\(countdown.secondsLeft(at: context.date))")
                    .font(.caption2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(PratoColor.textPrimary)
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }
}

#Preview("Saved and Health off") {
    VStack(spacing: 16) {
        UndoToast(
            message: Text(verbatim: "Refeição salva."),
            undoTitleKey: "Desfazer",
            countdown: UndoCountdown(startedAt: .now)
        ) {}
        UndoToast(
            message: Text(verbatim: "Refeição salva no Prato."),
            detail: Text(verbatim: "O Apple Saúde está desligado para o Prato."),
            undoTitleKey: "Desfazer",
            countdown: UndoCountdown(startedAt: .now)
        ) {}
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
