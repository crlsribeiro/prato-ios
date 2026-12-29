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
    @State private var pageHeight = 0.0
    @State private var actionsHeight = 0.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                // In the bar there is no room for it with accessibility sizes.
                if dynamicTypeSize.isAccessibilitySize {
                    QuestionnaireProgress(step: step).padding(.bottom, 20)
                }
                header.padding(.bottom, 28)
                content
                if !actionsAreFixed {
                    measuredActions
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 24)
            .padding(.vertical, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        // Without the button above the keyboard, any scroll closes it: the number pad has no key for that.
        .scrollDismissesKeyboard(actionsAreFixed ? .interactively : .immediately)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if actionsAreFixed {
                measuredActions
                    .padding(.horizontal, 24)
                    .background { fade }
            }
        }
        .onGeometryChange(for: Double.self) { $0.size.height } action: { pageHeight = $0 }
        .background { PratoColor.background.ignoresSafeArea() }
        .toolbar {
            if !dynamicTypeSize.isAccessibilitySize {
                ToolbarItem(placement: .principal) {
                    QuestionnaireProgress(step: step).frame(width: 180)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .onAppear { isTitleFocused = true }
    }

    /// More than 40% of the height, with large text or the keyboard, would hide the content.
    private var actionsAreFixed: Bool {
        pageHeight == 0 || actionsHeight <= pageHeight * 0.4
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

    private var measuredActions: some View {
        VStack(spacing: 4) { actions }
            .padding(.vertical, 8)
            .onGeometryChange(for: Double.self) { $0.size.height } action: { actionsHeight = $0 }
    }

    /// The text that scrolls behind the button disappears before it.
    private var fade: some View {
        VStack(spacing: 0) {
            LinearGradient(colors: [PratoColor.background.opacity(0), PratoColor.background],
                           startPoint: .top, endPoint: .bottom)
                .frame(height: 16)
            PratoColor.background
        }
        .padding(.top, -16)
        .ignoresSafeArea(edges: .bottom)
        .allowsHitTesting(false)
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
