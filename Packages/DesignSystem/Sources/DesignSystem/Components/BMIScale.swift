#if canImport(SwiftUI)
import SwiftUI

/// Scale of the BMI, from 15 to 40, with a marker and the limits written below.
/// At accessibility text sizes the limits become a list, one range for each line.
public struct BMIScale: View {
    public struct Range {
        let tone: BMIScaleTone
        let upperLimit: Double?
        let description: Text

        /// - Parameters:
        ///   - upperLimit: where the next range starts; `nil` in the last one.
        ///   - description: the line of the list ("Baixo peso: abaixo de 18,5").
        public init(_ tone: BMIScaleTone, upTo upperLimit: Double?, description: Text) {
            self.tone = tone
            self.upperLimit = upperLimit
            self.description = description
        }
    }

    private let value: Double
    private let ranges: [Range]
    private let label: Text

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameters:
    ///   - ranges: from the lowest to the highest.
    ///   - label: the only thing VoiceOver reads ("Seu IMC é 24,9, Adequado.").
    public init(value: Double, ranges: [Range], label: Text) {
        self.value = value
        self.ranges = ranges
        self.label = label
    }

    private var limits: [Double] {
        ranges.compactMap(\.upperLimit)
    }

    public var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            bar
            if dynamicTypeSize.isAccessibilitySize {
                list
            } else {
                limitNumbers
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(label)
    }

    private var bar: some View {
        GeometryReader { geometry in
            let segments = BMIScaleLayout(limits: limits).segments(width: geometry.size.width)
            ZStack(alignment: .leading) {
                ForEach(Array(zip(ranges, segments).enumerated()), id: \.offset) { _, item in
                    Capsule()
                        .fill(Color(hex: item.0.tone.hex))
                        .frame(width: item.1.width, height: BMIScaleLayout.barHeight)
                        .offset(x: item.1.start)
                }
                marker
                    .position(
                        x: BMIScaleLayout.markerCenter(of: value, width: geometry.size.width),
                        y: geometry.size.height / 2
                    )
            }
            .frame(maxHeight: .infinity)
        }
        .frame(height: Self.markerDiameter)
    }

    private static let markerDiameter = BMIScaleLayout.markerSize + 2 * BMIScaleLayout.markerOutline

    /// The outline has the color of the card, so it looks cut out of the bar.
    private var marker: some View {
        Circle()
            .fill(PratoColor.textPrimary)
            .padding(BMIScaleLayout.markerOutline)
            .background(PratoColor.surfaceRaised, in: Circle())
            .frame(width: Self.markerDiameter, height: Self.markerDiameter)
    }

    private var limitNumbers: some View {
        LimitNumbersLayout(fractions: limits.map(BMIScaleLayout.fraction)) {
            ForEach(limits, id: \.self) { limit in
                Text(limit, format: .number.precision(.fractionLength(0 ... 1)).locale(locale))
            }
        }
        .font(.footnote)
        .foregroundStyle(PratoColor.textSecondary)
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            ForEach(Array(ranges.enumerated()), id: \.offset) { _, range in
                range.description
            }
        }
        .font(.footnote)
        .foregroundStyle(PratoColor.textSecondary)
        .fixedSize(horizontal: false, vertical: true)
    }
}

/// Centers each number under its limit.
private struct LimitNumbersLayout: Layout {
    let fractions: [Double]

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache _: inout ()) -> CGSize {
        let height = subviews.map { $0.sizeThatFits(.unspecified).height }.max() ?? 0
        return CGSize(width: proposal.replacingUnspecifiedDimensions().width, height: height)
    }

    func placeSubviews(in bounds: CGRect, proposal _: ProposedViewSize, subviews: Subviews, cache _: inout ()) {
        for (subview, fraction) in zip(subviews, fractions) {
            let point = CGPoint(x: bounds.minX + fraction * bounds.width, y: bounds.minY)
            subview.place(at: point, anchor: .top, proposal: .unspecified)
        }
    }
}
#endif
