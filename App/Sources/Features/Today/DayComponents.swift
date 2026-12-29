import DesignSystem
import SwiftUI

/// Day bar: previous day, title, next day (off on today) and settings.
struct DayBar: View {
    let title: DayTitle
    let canGoForward: Bool
    let onPrevious: () -> Void
    let onNext: () -> Void
    let onSettings: () -> Void

    var body: some View {
        HStack(spacing: 4) {
            barButton("chevron.left", label: "today.a11y.previousDay", action: onPrevious)
            title.text
                .font(.title2.weight(.semibold))
                .frame(maxWidth: .infinity)
                .accessibilityAddTraits(.isHeader)
            barButton("chevron.right", label: "today.a11y.nextDay", action: onNext)
                .disabled(!canGoForward)
                .opacity(canGoForward ? 1 : 0.3)
            barButton("gearshape", label: "settings.title", action: onSettings)
        }
        .foregroundStyle(PratoColor.textPrimary)
    }

    private func barButton(
        _ systemImage: String,
        label: LocalizedStringKey,
        action: @escaping () -> Void
    ) -> some View {
        Button(action: action) {
            Image(systemName: systemImage)
                .font(.headline)
                .frame(width: 44, height: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(label))
    }
}

extension DayTitle {
    var text: Text {
        switch self {
        case .today: Text("today.title")
        case .yesterday: Text("today.yesterday")
        case let .date(date):
            Text(date.formatted(.dateTime.weekday(.abbreviated).day().month(.abbreviated)))
        }
    }
}

/// Total of the day in big type, macros below; "~" when a photo estimate is included.
struct DaySummaryHeader: View {
    let summary: DaySummary

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: 12) {
            VStack(spacing: 2) {
                totalText
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(summary.kcal)))
                if summary.includesEstimates {
                    Text("today.includesEstimates")
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
            }
            .accessibilityElement(children: .combine)
            MacroTileStack(
                protein: summary.protein,
                carbs: summary.carbs,
                fat: summary.fat,
                isApproximate: summary.includesEstimates
            )
        }
        .foregroundStyle(PratoColor.textPrimary)
        .padding(.vertical, 8)
    }

    private var totalText: Text {
        summary.includesEstimates
            ? Text("today.total.approx \(summary.kcal.formatted())")
            : Text("today.total \(summary.kcal.formatted())")
    }
}

/// Discreet warning when the store opened in memory only.
struct TemporaryStorageBanner: View {
    var body: some View {
        Label("today.temporaryStorage", systemImage: "exclamationmark.triangle")
            .font(.footnote)
            .foregroundStyle(PratoColor.textSecondary)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 14))
    }
}
