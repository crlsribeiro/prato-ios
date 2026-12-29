import DesignSystem
import SwiftUI

/// What every screen of the questionnaire has: progress, title, supporting text, content and the main action
/// fixed at the bottom. Everything scrolls, so nothing is cut with large text.
struct QuestionnairePage<Content: View, Actions: View>: View {
    let step: Int
    let title: Text
    var message: Text?
    var systemImage: String?
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        QuestionnaireScroll {
            // In the bar there is no room for it with accessibility sizes.
            if dynamicTypeSize.isAccessibilitySize {
                QuestionnaireProgress(step: step).padding(.bottom, 20)
            }
            header.padding(.bottom, 28)
            content
        } actions: {
            actions
        }
        .toolbar {
            if !dynamicTypeSize.isAccessibilitySize {
                ToolbarItem(placement: .principal) {
                    QuestionnaireProgress(step: step).frame(width: 180)
                }
            }
        }
        .onAppear { isTitleFocused = true }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let systemImage {
                Image(systemName: systemImage)
                    .font(.system(size: 40))
                    .foregroundStyle(PratoColor.accent)
                    .padding(.bottom, 12)
                    .accessibilityHidden(true)
            }
            title
                .font(.largeTitle.bold())
                .foregroundStyle(PratoColor.textPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityFocused($isTitleFocused)
            message?
                .font(.body)
                .foregroundStyle(PratoColor.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
    }
}

private struct QuestionnaireProgress: View {
    let step: Int
    private static let count = 4

    var body: some View {
        StepBar(step: step, count: Self.count, label: Text("goal.a11y.step \(step) \(Self.count)"))
    }
}

/// The quiet explanation under the options.
struct QuestionnaireFootnote: View {
    let text: Text
    var systemImage: String?

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if let systemImage {
                Image(systemName: systemImage)
                    .foregroundStyle(PratoColor.accent)
                    .accessibilityHidden(true)
            }
            text
                .foregroundStyle(PratoColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.footnote)
    }
}
