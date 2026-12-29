import Core
import DesignSystem
import SwiftUI

/// "Seu IMC": the number, its classification and the scale. No sentence judges the body (RN16).
struct BMICard: View {
    let bmi: BodyMassIndex

    @Environment(\.locale) private var locale

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            // The scale already says it, in one element.
            ValueRow(title: Text("bmi.title"), value: Text("bmi.value \(number) \(name(of: bmi.category))"))
                .accessibilityHidden(true)
            BMIScale(
                value: Double(bmi.tenths) / 10,
                ranges: ranges,
                label: Text("bmi.a11y \(number) \(name(of: bmi.category))")
            )
            if bmi.scale == .sixtyPlus {
                Text("bmi.scale60")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .resultCard()
    }

    /// Always with one decimal: "25,0".
    private var number: String {
        (Double(bmi.tenths) / 10).formatted(.number.precision(.fractionLength(1)).locale(locale))
    }

    private func name(of category: BodyMassIndex.Category) -> Text {
        switch category {
        case .low: Text("bmi.low")
        case .adequate: Text("bmi.adequate")
        case .overweight: Text("bmi.over")
        case .obesity: Text("bmi.obesity")
        }
    }

    private var ranges: [BMIScale.Range] {
        let limits = bmi.scale.limits.map { Double($0) / 10 }
        let texts = limits.map { $0.formatted(.number.precision(.fractionLength(0 ... 1)).locale(locale)) }
        let (low, adequate) = (name(of: .low), name(of: .adequate))
        let (over, obesity) = (name(of: .overweight), name(of: .obesity))
        switch bmi.scale {
        case .adult:
            return [
                .init(.low, upTo: limits[0], description: Text("bmi.range.below \(low) \(texts[0])")),
                .init(.adequate, upTo: limits[1],
                      description: Text("bmi.range.fromBelow \(adequate) \(texts[0]) \(texts[1])")),
                .init(.overweight, upTo: limits[2],
                      description: Text("bmi.range.fromBelow \(over) \(texts[1]) \(texts[2])")),
                .init(.obesity, upTo: nil, description: Text("bmi.range.from \(obesity) \(texts[2])"))
            ]
        case .sixtyPlus:
            return [
                .init(.low, upTo: limits[0], description: Text("bmi.range.below \(low) \(texts[0])")),
                .init(.adequate, upTo: limits[1],
                      description: Text("bmi.range.through \(adequate) \(texts[0]) \(texts[1])")),
                .init(.overweight, upTo: nil, description: Text("bmi.range.above \(over) \(texts[1])"))
            ]
        }
    }
}

extension View {
    /// The card of the result: raised surface, radius 24.
    func resultCard() -> some View {
        padding(.horizontal, 20)
            .padding(.vertical, 16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 24))
    }
}

#if DEBUG
#Preview("Adult and 60 or older") {
    VStack(spacing: 14) {
        BMICard(bmi: BodyMassIndex(body: BodyMeasures(age: 30, heightCm: 165, weightTenths: 680, sex: .female)))
        BMICard(bmi: BodyMassIndex(body: BodyMeasures(age: 65, heightCm: 160, weightTenths: 700, sex: .female)))
    }
    .padding(24)
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
