#if canImport(SwiftUI)
import SwiftUI

/// Progress of a questionnaire: one bar for each step.
public struct StepBar: View {
    private let step: Int
    private let count: Int
    private let label: Text

    /// - Parameters:
    ///   - step: the current one, starting at 1.
    ///   - label: what VoiceOver reads ("Passo 1 de 4").
    public init(step: Int, count: Int = 4, label: Text) {
        self.step = step
        self.count = count
        self.label = label
    }

    public var body: some View {
        HStack(spacing: StepBarAppearance.spacing) {
            ForEach(Array(StepBarAppearance(step: step, count: count).litBars.enumerated()), id: \.offset) { _, isLit in
                Capsule()
                    .fill(isLit ? PratoColor.accent : PratoColor.textSecondary.opacity(0.25))
            }
        }
        .frame(height: StepBarAppearance.height)
        .animation(.easeInOut(duration: 0.2), value: step)
        .accessibilityElement()
        .accessibilityLabel(label)
    }
}
#endif
