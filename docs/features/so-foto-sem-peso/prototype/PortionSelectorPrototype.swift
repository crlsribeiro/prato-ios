// Prototype only: the "Quanto de cada" section (decision for PRD open question 2).
// One row per food on the plate, each with Pouco · Normal · Bastante one tap away.
import DesignSystem
import SwiftUI

/// Three options in a glass track; the accent pill slides to the chosen one.
/// Selected = filled pill + semibold text (never color only).
/// VoiceOver: one adjustable element ("Porção de arroz, Normal"; swipe up/down).
struct ProtoPortionSelector: View {
    let foodName: String
    @Binding var portion: ProtoPortion

    @Namespace private var pill
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var segmentHeight = 36.0

    var body: some View {
        ViewThatFits(in: .horizontal) {
            segments(HStackLayout(spacing: 2))
            // Accessibility text sizes: the three options stack instead of truncating.
            segments(VStackLayout(spacing: 2))
        }
        .sensoryFeedback(.selection, trigger: portion)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(verbatim: "Porção de \(foodName.lowercased())"))
        .accessibilityValue(Text(verbatim: portion.title))
        .accessibilityHint(Text(verbatim: "Deslize para cima ou para baixo para mudar."))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: portion = portion.more
            case .decrement: portion = portion.less
            @unknown default: break
            }
        }
    }

    private func segments(_ layout: some Layout) -> some View {
        layout {
            ForEach(ProtoPortion.allCases) { option in
                segment(option)
            }
        }
        .padding(4)
        .pratoGlass(in: RoundedRectangle(cornerRadius: (segmentHeight + 8) / 2))
    }

    private func segment(_ option: ProtoPortion) -> some View {
        let isSelected = option == portion
        return Button {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : .snappy(duration: 0.25)) {
                portion = option
            }
        } label: {
            Text(verbatim: option.title)
                .font(.subheadline.weight(isSelected ? .semibold : .regular))
                .foregroundStyle(isSelected ? PratoColor.onAccent : PratoColor.textPrimary)
                .lineLimit(1)
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: segmentHeight)
                .background {
                    if isSelected {
                        Capsule()
                            .fill(PratoColor.accent)
                            .matchedGeometryEffect(id: "pill", in: pill)
                    }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

/// "Quanto de cada": only in the photo-only result. Rows follow the chip order.
struct ProtoPortionSection: View {
    let foods: [ProtoSkipFood]
    @Binding var portions: [ProtoSkipFood: ProtoPortion]
    var showsFirstTimeTip = false
    var onDismissTip: () -> Void = {}

    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "Quanto de cada")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            if showsFirstTimeTip {
                tip
            }
            VStack(spacing: 8) {
                ForEach(foods) { food in
                    row(food)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ food: ProtoSkipFood) -> some View {
        let binding = Binding(
            get: { portions[food] ?? .normal },
            set: { portions[food] = $0 }
        )
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            Text(verbatim: food.name)
                .font(.body)
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, alignment: .leading)
                .accessibilityHidden(true)
            if !typeSize.isAccessibilitySize { Spacer(minLength: 0) }
            ProtoPortionSelector(foodName: food.name, portion: binding)
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : 260)
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
    }

    /// First photo-only result only (TipKit in the app; static card here).
    private var tip: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "hand.tap")
                .foregroundStyle(PratoColor.accent)
                .accessibilityHidden(true)
            Text(verbatim: "Sem balança, eu uso a porção típica de cada alimento. Ajuste aqui se tiver mais ou menos.")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
            Button(action: onDismissTip) {
                Image(systemName: "xmark")
                    .font(.footnote.weight(.semibold))
                    .frame(width: 44, height: 44)
            }
            .buttonStyle(.plain)
            .foregroundStyle(PratoColor.textSecondary)
            .accessibilityLabel(Text(verbatim: "Fechar dica"))
        }
        .padding(.leading, 12)
        .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 14))
    }
}

private struct ProtoPortionSectionPreview: View {
    @State private var portions: [ProtoSkipFood: ProtoPortion] = [
        ProtoSkipData.rice: .normal, ProtoSkipData.beans: .small, ProtoSkipData.chicken: .large
    ]
    var showsTip = true

    var body: some View {
        ScrollView {
            ProtoPortionSection(
                foods: [ProtoSkipData.rice, ProtoSkipData.beans, ProtoSkipData.chicken],
                portions: $portions,
                showsFirstTimeTip: showsTip
            )
            .padding(20)
        }
        .background(PratoColor.background)
        .foregroundStyle(PratoColor.textPrimary)
        .preferredColorScheme(.dark)
    }
}

#Preview("Quanto de cada") {
    ProtoPortionSectionPreview()
}

#Preview("Quanto de cada · Dynamic Type AX3") {
    ProtoPortionSectionPreview(showsTip: false)
        .dynamicTypeSize(.accessibility3)
}

#Preview("Quanto de cada · escala de cinza") {
    ProtoPortionSectionPreview(showsTip: false)
        .grayscale(1)
}
