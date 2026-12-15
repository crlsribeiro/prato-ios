import DesignSystem
import SwiftUI

/// The bottom of the plate: "Listen again" next to the main action and, in phase B with the
/// `skipWeight` flag, "Skip weight" as a text button under the capsule (one main action, never two capsules).
struct PlateActionBar: View {
    let viewModel: PlateViewModel
    let silentTip: SilentModeTip
    let onEnterWeight: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            HStack(spacing: 10) {
                if viewModel.state.value != nil {
                    ReplayButton(
                        isSpeaking: viewModel.isSpeaking,
                        hasUnheardResult: viewModel.hasUnheardResult
                    ) {
                        silentTip.invalidate(reason: .actionPerformed)
                        viewModel.replay()
                    }
                }
                primaryButton
            }
            if viewModel.canSkipWeight {
                PlateSecondaryAction("plate.cta.skipWeight", hint: "plate.a11y.skipWeight.hint") {
                    viewModel.skipWeight()
                }
                .transition(.opacity)
            }
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch viewModel.phase {
        case .choosing:
            PrimaryActionButton("plate.cta.chooseFirst") {}
                .disabled(true)
        case .needsWeight:
            PrimaryActionButton("plate.cta.enterWeight", systemImage: "scalemass", action: onEnterWeight)
                .accessibilityHint(Text("plate.a11y.enterWeight.hint"))
        case .result:
            if viewModel.state.error != nil {
                PrimaryActionButton("action.tryAgain", action: viewModel.retry)
            } else {
                PrimaryActionButton("plate.cta.confirm", action: viewModel.confirm)
            }
        }
    }
}

/// Secondary action of phase B: accent text, full width, 44 pt tall, no icon.
/// If a second screen needs it, promote it to the design system.
struct PlateSecondaryAction: View {
    private let titleKey: LocalizedStringKey
    private let hintKey: LocalizedStringKey
    private let action: () -> Void

    init(_ titleKey: LocalizedStringKey, hint hintKey: LocalizedStringKey, action: @escaping () -> Void) {
        self.titleKey = titleKey
        self.hintKey = hintKey
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Text(titleKey)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PratoColor.accent)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity, minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityHint(Text(hintKey))
    }
}
