import DesignSystem
import SwiftUI

/// Prato already deleted its part; the access is removed by the person, at Apple. Without a server the
/// app cannot do it, and never says that it did (RN12).
struct AccountDeletedSheet: View {
    static let stepKeys = ["account.deleted.step1", "account.deleted.step2", "account.deleted.step3"]
    static let appleAccountURL = URL(string: "https://account.apple.com")

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @AccessibilityFocusState private var isTitleFocused: Bool

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                Image(systemName: "checkmark.circle")
                    .font(.system(size: 44))
                    .foregroundStyle(PratoColor.accent)
                    .accessibilityHidden(true)
                Text("account.deleted.title")
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                Text("account.deleted.body")
                    .foregroundStyle(PratoColor.textSecondary)
                steps
                Text("account.deleted.mealsStay")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                // Fixed at the bottom, they would cover half of the steps.
                if typeSize.isAccessibilitySize { actions }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(24)
            .padding(.top, 16)
        }
        .scrollBounceBehavior(.basedOnSize)
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if !typeSize.isAccessibilitySize {
                actions
                    .padding(.horizontal, 24)
                    .padding(.vertical, 8)
                    .background(PratoColor.surfaceRaised)
            }
        }
        .foregroundStyle(PratoColor.textPrimary)
        .presentationBackground(PratoColor.surfaceRaised)
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
        .onAppear { isTitleFocused = true }
    }

    private var steps: some View {
        VStack(alignment: .leading, spacing: 16) {
            ForEach(Array(Self.stepKeys.enumerated()), id: \.element) { index, key in
                HStack(alignment: .firstTextBaseline, spacing: 14) {
                    Text(index + 1, format: .number)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(PratoColor.accent)
                    Text(LocalizedStringKey(key))
                }
                .accessibilityElement(children: .combine)
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(uiColor: .tertiarySystemBackground), in: RoundedRectangle(cornerRadius: 18))
    }

    private var actions: some View {
        VStack(spacing: 8) {
            PrimaryActionButton("account.deleted.gotIt") { dismiss() }
            Button(action: openAppleAccount) {
                Text("account.deleted.openWeb")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
    }

    private func openAppleAccount() {
        guard let url = Self.appleAccountURL else { return }
        openURL(url)
    }
}

#if DEBUG
#Preview("Conta apagada") {
    Color.black.sheet(isPresented: .constant(true)) { AccountDeletedSheet() }
}

#Preview("Conta apagada, XXXL") {
    Color.black.sheet(isPresented: .constant(true)) { AccountDeletedSheet().dynamicTypeSize(.accessibility3) }
}
#endif
