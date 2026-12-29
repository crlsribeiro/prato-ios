import DesignSystem
import SwiftUI

/// Content that scrolls and the main action fixed at the bottom, so nothing is cut with large text.
struct QuestionnaireScroll<Content: View, Actions: View>: View {
    @ViewBuilder let content: Content
    @ViewBuilder let actions: Actions

    @State private var pageHeight = 0.0
    @State private var actionsHeight = 0.0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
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
        .navigationBarTitleDisplayMode(.inline)
    }

    /// More than 40% of the height, with large text or the keyboard, would hide the content.
    private var actionsAreFixed: Bool {
        pageHeight == 0 || actionsHeight <= pageHeight * 0.4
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
