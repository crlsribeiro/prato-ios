#if canImport(SwiftUI)
import SwiftUI

/// Progress of a questionnaire: one bar for each step.
public struct StepBar: View {
    private let step: Int
    private let count: Int
    private let currentFill: Double
    private let label: Text

    /// - Parameters:
    ///   - step: the current one, starting at 1.
    ///   - currentFill: how much of the current bar is lit, from the left. Who changes it animates it.
    ///   - label: what VoiceOver reads ("Passo 1 de 4").
    public init(step: Int, count: Int = 4, currentFill: Double = 1, label: Text) {
        self.step = step
        self.count = count
        self.currentFill = currentFill
        self.label = label
    }

    private var appearance: StepBarAppearance {
        StepBarAppearance(step: step, count: count, currentFill: currentFill)
    }

    public var body: some View {
        HStack(spacing: StepBarAppearance.spacing) {
            ForEach(Array(appearance.litAmounts.enumerated()), id: \.offset) { _, amount in
                Rectangle()
                    .fill(PratoColor.textSecondary.opacity(0.25))
                    .overlay {
                        Rectangle()
                            .fill(PratoColor.accent)
                            .scaleEffect(x: amount, anchor: .leading)
                    }
                    .clipShape(Capsule())
            }
        }
        .frame(height: StepBarAppearance.height)
        .animation(.easeInOut(duration: 0.2), value: step)
        .accessibilityElement()
        .accessibilityLabel(label)
    }
}
#endif
