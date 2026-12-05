import Core
import DesignSystem
import SwiftUI

/// "Peso da balança": grams or kilos, the conversion always visible, out-of-range blocked (RN6, RN8).
struct WeightSheet: View {
    let initialGrams: Int?
    /// Called only with a valid weight.
    let onCalculate: (String) -> Void

    @State private var text = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.locale) private var locale
    @ScaledMetric(relativeTo: .largeTitle) private var fieldSize = 48.0

    private var feedback: WeightFeedback {
        WeightFeedback(text)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                Text("weight.title")
                    .font(.headline)
                    .accessibilityAddTraits(.isHeader)
                field
                feedbackLine
                    .animation(.easeInOut(duration: 0.15), value: feedback)
                Text("weight.tare")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .multilineTextAlignment(.center)
                PrimaryActionButton("weight.calculate", action: calculate)
                    .disabled(!feedback.canCalculate)
            }
            .padding(24)
            .foregroundStyle(PratoColor.textPrimary)
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.medium, .large])
        .presentationBackground(.ultraThinMaterial)
        .sensoryFeedback(.warning, trigger: feedback.isOutOfRange) { _, isOutOfRange in isOutOfRange }
        .onAppear {
            text = initialGrams.map(String.init) ?? ""
            isFocused = true
        }
    }

    private var field: some View {
        TextField(text: $text, prompt: Text(verbatim: "0")) {
            Text("weight.a11y.field")
        }
        .font(.system(size: fieldSize, weight: .semibold, design: .rounded))
        .multilineTextAlignment(.center)
        .keyboardType(.decimalPad)
        .focused($isFocused)
        .padding(.vertical, 8)
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .strokeBorder(feedback.isOutOfRange ? PratoColor.warning : .clear, lineWidth: 1.5)
        }
    }

    @ViewBuilder
    private var feedbackLine: some View {
        switch feedback {
        case .hint:
            Text("weight.hint")
                .font(.subheadline)
                .foregroundStyle(PratoColor.textSecondary)
        case let .conversion(grams):
            Text("weight.conversion \(formatted(grams))")
                .font(.title3.weight(.semibold))
                .foregroundStyle(PratoColor.accent)
                .contentTransition(.numericText(value: Double(grams)))
        case let .outOfRange(grams, tooHigh):
            Label {
                tooHigh ? Text("weight.tooHigh \(formatted(grams))") : Text("weight.outOfRange")
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
            }
            .font(.subheadline)
            .foregroundStyle(PratoColor.warning)
        }
    }

    private func formatted(_ grams: Int) -> String {
        grams.formatted(.number.locale(locale))
    }

    private func calculate() {
        guard feedback.canCalculate else { return }
        onCalculate(text)
        dismiss()
    }
}

#if DEBUG
#Preview("Empty") {
    Color.black.sheet(isPresented: .constant(true)) {
        WeightSheet(initialGrams: nil) { _ in }
    }
}
#endif
