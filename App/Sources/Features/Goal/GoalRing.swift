import DesignSystem
import SwiftUI

/// The ring of the result: it closes while the number counts up to the goal. Without a goal it is only an
/// outline with the cutlery, which cannot be read as progress.
struct GoalRing: View {
    /// `nil` when there is no goal: no number shows.
    let goal: Int?
    /// 148 instead of 202, in short iPhones.
    let isCompact: Bool

    @State private var progress = 0.0
    /// For the haptic, when the ring closes.
    @State private var closings = 0
    @ScaledMetric(relativeTo: .largeTitle) private var textScale = 1.0
    @ScaledMetric(relativeTo: .largeTitle) private var largeNumberSize = 40.0
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.questionnaireRing) private var handoff

    private static let diameter = 202.0

    var body: some View {
        content
            .sensoryFeedback(.success, trigger: closings)
            .onAppear(perform: close)
    }

    @ViewBuilder
    private var content: some View {
        if let goal {
            Group {
                if dynamicTypeSize.isAccessibilitySize {
                    VStack(alignment: .leading, spacing: 16) {
                        ring
                        numbers(goal, size: largeNumberSize, font: .title3, alignment: .leading)
                    }
                } else {
                    ring.overlay {
                        numbers(goal, size: ringSize * 52 / Self.diameter, font: labelFont, alignment: .center)
                    }
                }
            }
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("goal.result.a11y.perDay \(goal)"))
        } else {
            PlateCutlery(diameter: ringSize)
                .overlay { Circle().strokeBorder(PratoColor.textSecondary.opacity(0.4), lineWidth: 2) }
                .accessibilityHidden(true)
        }
    }

    /// Only the ring goes to the camera; the number fades out with this screen.
    private var ring: some View {
        PlateMark(diameter: ringSize, progress: progress) { EmptyView() }
            .opacity(handoff.hasLeft ? 0 : 1)
            .animation(nil, value: handoff.hasLeft)
            .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { handoff.onResult($0) }
    }

    private func numbers(_ goal: Int, size: Double, font: Font, alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 0) {
            Text("goal.about").font(font)
            CountingNumber(value: progress * Double(goal))
                .font(.system(size: size, weight: .bold, design: .rounded))
                .foregroundStyle(PratoColor.textPrimary)
            Text("goal.result.perDay").font(font)
        }
        .foregroundStyle(PratoColor.textSecondary)
        .fixedSize()
    }

    private var labelFont: Font {
        .system(size: max(15, ringSize * 17 / Self.diameter))
    }

    /// The text inside grows with the ring, up to 1.6 times. With accessibility sizes it leaves the ring.
    private var ringSize: Double {
        if dynamicTypeSize.isAccessibilitySize { return 160 }
        return (isCompact ? 148 : Self.diameter) * min(max(textScale, 1), 1.6)
    }

    private func close() {
        guard progress == 0 else { return }
        if reduceMotion {
            progress = 1
            closed()
        } else {
            withAnimation(.easeOut(duration: 0.7)) { progress = 1 } completion: { closed() }
        }
    }

    private func closed() {
        if goal != nil { closings += 1 }
    }
}

/// Shows each step of an animated number.
private struct CountingNumber: View, Animatable {
    var value: Double

    @Environment(\.locale) private var locale

    nonisolated var animatableData: Double {
        get { value }
        set { value = newValue }
    }

    var body: some View {
        Text(Int(value.rounded()), format: .number.locale(locale))
            .monospacedDigit()
    }
}

#if DEBUG
#Preview("Goal and no goal") {
    VStack(spacing: 32) {
        GoalRing(goal: 1650, isCompact: false)
        GoalRing(goal: 1650, isCompact: true)
        GoalRing(goal: nil, isCompact: true)
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
