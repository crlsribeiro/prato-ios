import DesignSystem
import SwiftUI

/// What the sheet says about the meals. Plain values, tested without UI.
struct AccountDeletedModel: Equatable {
    enum Meals: Equatable {
        /// Only the account was deleted.
        case stayed
        /// `nil`: Apple Health is still deleting.
        case deleted(inHealth: HealthSyncCoordinator.DeleteAllOutcome?)
        case couldNotDelete
    }

    let meals: Meals

    var titleKey: String {
        if case .deleted = meals { return "account.deleted.withMeals.title" }
        return "account.deleted.title"
    }

    var mealsKey: String {
        switch meals {
        case .stayed: "account.deleted.mealsStay"
        case .couldNotDelete: "account.deleted.mealsFailed"
        case .deleted(inHealth: .none): "account.deleted.healthWorking"
        case .deleted(inHealth: .nothingThere): "account.deleted.withMeals.onlyPrato"
        case .deleted(inHealth: .deleted): "account.deleted.withMeals.body"
        case .deleted(inHealth: .queued): "account.deleted.healthPending"
        case .deleted(inHealth: .mayStay): "account.deleted.healthMayStay"
        }
    }

    /// Amber, only when something is left. The text says it too.
    var warningIcon: String? {
        switch meals {
        case .couldNotDelete: "exclamationmark.triangle"
        case .deleted(inHealth: .queued): "arrow.clockwise.heart"
        case .deleted(inHealth: .mayStay): "heart.slash"
        case .stayed, .deleted: nil
        }
    }

    var isWorking: Bool { meals == .deleted(inHealth: nil) }
}

/// Prato already deleted its part; the access is removed by the person, at Apple. Without a server the
/// app cannot do it, and never says that it did (RN12).
struct AccountDeletedSheet: View {
    static let stepKeys = ["account.deleted.step1", "account.deleted.step2", "account.deleted.step3"]
    static let appleAccountURL = URL(string: "https://account.apple.com")

    let model: AccountDeletedModel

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
                Text(LocalizedStringKey(model.titleKey))
                    .font(.title2.weight(.bold))
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityFocused($isTitleFocused)
                Text("account.deleted.body")
                    .foregroundStyle(PratoColor.textSecondary)
                steps
                mealsLine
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
        // The line changes after VoiceOver may have read it.
        .onChange(of: model) { _, model in
            AccessibilityNotification.Announcement(String(localized: .init(model.mealsKey))).post()
        }
    }

    private var mealsLine: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            if model.isWorking {
                ProgressView().controlSize(.small)
            } else if let icon = model.warningIcon {
                Image(systemName: icon)
                    .foregroundStyle(PratoColor.warning)
                    .accessibilityHidden(true)
            }
            Text(LocalizedStringKey(model.mealsKey))
                .foregroundStyle(PratoColor.textSecondary)
        }
        .font(.footnote)
        .accessibilityElement(children: .combine)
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
    Color.black.sheet(isPresented: .constant(true)) { AccountDeletedSheet(model: .init(meals: .stayed)) }
}

#Preview("Conta e refeições apagadas") {
    Color.black.sheet(isPresented: .constant(true)) {
        AccountDeletedSheet(model: .init(meals: .deleted(inHealth: .deleted)))
    }
}

#Preview("Apple Saúde na fila, XXXL") {
    Color.black.sheet(isPresented: .constant(true)) {
        AccountDeletedSheet(model: .init(meals: .deleted(inHealth: .queued))).dynamicTypeSize(.accessibility3)
    }
}
#endif
