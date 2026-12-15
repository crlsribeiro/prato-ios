import DesignSystem
import SwiftUI

/// The bottom of the plate: "Listen again" next to the main action and, in phase B with the
/// `skipWeight` flag, "Skip weight" as a text button under the capsule (one main action, never two capsules).
/// With the habit (3c) the two swap: "Ver estimativa" is the capsule and "Informar peso" the text.
struct PlateActionBar: View {
    let viewModel: PlateViewModel
    let silentTip: SilentModeTip
    let onEnterWeight: () -> Void

    var body: some View {
        VStack(spacing: 4) {
            if viewModel.estimateGoesFirst, viewModel.showsHabitNote {
                HabitNote()
                    .transition(.opacity)
            }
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
            if viewModel.estimateGoesFirst {
                PlateSecondaryAction("plate.cta.enterWeight", hint: "plate.a11y.enterWeight.hint", action: enterWeight)
                    .transition(.opacity)
            } else if viewModel.canSkipWeight {
                PlateSecondaryAction("plate.cta.skipWeight", hint: "plate.a11y.skipWeight.hint") {
                    viewModel.skipWeight()
                }
                .transition(.opacity)
            }
        }
    }

    private func enterWeight() {
        viewModel.habitNoteSeen()
        onEnterWeight()
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch viewModel.phase {
        case .choosing:
            PrimaryActionButton("plate.cta.chooseFirst") {}
                .disabled(true)
        case .needsWeight:
            if viewModel.estimateGoesFirst {
                PrimaryActionButton("plate.cta.seeEstimate", systemImage: "camera.viewfinder") {
                    viewModel.skipWeight()
                }
                .accessibilityHint(Text("plate.a11y.skipWeight.hint"))
            } else {
                PrimaryActionButton("plate.cta.enterWeight", systemImage: "scalemass", action: enterWeight)
                    .accessibilityHint(Text("plate.a11y.enterWeight.hint"))
            }
        case .result:
            if viewModel.state.error != nil {
                PrimaryActionButton("action.tryAgain", action: viewModel.retry)
            } else {
                PrimaryActionButton("plate.cta.confirm", action: viewModel.confirm)
            }
        }
    }
}

/// "Deixei a estimativa na frente: você tem pulado o peso." Once per inversion, above the buttons
/// (read before them by VoiceOver).
struct HabitNote: View {
    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Image(systemName: "sparkles")
                .foregroundStyle(PratoColor.accent)
                .accessibilityHidden(true)
            Text("plate.habit.note")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 6)
        .accessibilityElement(children: .combine)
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
