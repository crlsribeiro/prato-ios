#if canImport(SwiftUI)
import SwiftUI

/// Ring with the calorie number inside. Dashed for estimates, solid accent for real weight.
/// The change from dashed to solid animates; with Reduce Motion it is a short fade.
/// At accessibility text sizes the ring gives way to large inline text with a small ring glyph.
public struct ConfidenceRing: View {
    private let state: ConfidenceRingState

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .largeTitle) private var textScale = 1.0

    public init(_ state: ConfidenceRingState) {
        self.state = state
    }

    private var appearance: ConfidenceRingAppearance { ConfidenceRingAppearance(state) }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                inlineLayout
            } else {
                ringLayout
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6), value: state)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    private var ringLayout: some View {
        let diameter = ConfidenceRingAppearance.scaledSize(ConfidenceRingAppearance.diameter, by: textScale)
        return ZStack {
            ring
            content
                .padding(.horizontal, 16)
        }
        .frame(width: diameter, height: diameter)
    }

    private var inlineLayout: some View {
        HStack(spacing: 12) {
            ring
                .frame(width: 28, height: 28)
            content
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var ring: some View {
        Circle()
            .stroke(
                Color(hex: appearance.strokeHex),
                style: StrokeStyle(lineWidth: ConfidenceRingAppearance.lineWidth, lineCap: .round, dash: dash)
            )
            .shadow(color: appearance.glows ? PratoColor.accent.opacity(0.45) : .clear, radius: 10)
    }

    private var dash: [CGFloat] {
        appearance.dash.map { CGFloat($0) }
    }

    @ViewBuilder
    private var content: some View {
        if let number = state.numberText(locale: locale) {
            VStack(spacing: 2) {
                Text(verbatim: number)
                    .font(numberFont)
                    .foregroundStyle(PratoColor.textPrimary)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: numericValue))
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text("plate.kcal", bundle: .main)
                    .font(.title3)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        } else if let symbol = appearance.symbol {
            Text(verbatim: symbol)
                .font(.system(size: scaledNumberSize, weight: .semibold, design: .rounded))
                .foregroundStyle(PratoColor.textSecondary)
        } else if let systemImage = appearance.systemImage {
            Image(systemName: systemImage)
                .font(.system(size: scaledNumberSize * 0.75, weight: .semibold))
                .foregroundStyle(Color(hex: appearance.strokeHex))
        }
    }

    private var scaledNumberSize: CGFloat {
        ConfidenceRingAppearance.scaledSize(appearance.numberBaseSize, by: textScale)
    }

    private var numberFont: Font {
        let weight: Font.Weight = state.level == .weighed ? .bold : .semibold
        return .system(size: scaledNumberSize, weight: weight, design: .rounded)
    }

    private var numericValue: Double {
        switch state {
        case let .weighed(kcal, _): Double(kcal)
        case let .photo(low, _): Double(low)
        case .awaiting, .failed: 0
        }
    }

    private var accessibilityText: Text {
        switch state {
        case .awaiting:
            Text("ring.a11y.awaiting", bundle: .main)
        case .failed:
            Text("ring.a11y.failed", bundle: .main)
        case let .photo(low, high):
            Text("ring.a11y.photo \(low) \(high)", bundle: .main)
        case let .weighed(kcal, marginPercent):
            Text("ring.a11y.weighed \(kcal) \(marginPercent)", bundle: .main)
        }
    }
}

#Preview("States") {
    ScrollView {
        VStack(spacing: 32) {
            ConfidenceRing(.awaiting)
            ConfidenceRing(.photo(low: 520, high: 760))
            ConfidenceRing(.weighed(kcal: 640, marginPercent: 15))
            ConfidenceRing(.failed)
        }
        .padding()
    }
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Dashed to solid") {
    @Previewable @State var isWeighed = false
    VStack(spacing: 24) {
        ConfidenceRing(isWeighed ? .weighed(kcal: 640, marginPercent: 15) : .photo(low: 520, high: 760))
        Button(isWeighed ? "Photo" : "Weigh") { isWeighed.toggle() }
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility XXXL") {
    VStack(spacing: 24) {
        ConfidenceRing(.photo(low: 1_040, high: 1_560))
        ConfidenceRing(.weighed(kcal: 1_240, marginPercent: 15))
    }
    .padding()
    .background(PratoColor.background)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}
#endif
