#if canImport(SwiftUI)
import SwiftUI

/// A food the user can put on (or take off) the plate.
/// Selected: accent with a checkmark. Suggested by the photo: accent with sparkles.
/// Problem: warning outline and triangle. Not selected: glass.
/// For portions, attach a `.contextMenu` and an `.accessibilityAction` where the chip is used.
public struct FoodChip: View {
    private let titleKey: LocalizedStringKey
    private let state: FoodChipState
    private let action: () -> Void

    @ScaledMetric(relativeTo: .subheadline) private var minimumHeight = FoodChipAppearance.minimumHeight

    public init(_ titleKey: LocalizedStringKey, state: FoodChipState, action: @escaping () -> Void) {
        self.titleKey = titleKey
        self.state = state
        self.action = action
    }

    private var appearance: FoodChipAppearance { FoodChipAppearance(state) }

    public var body: some View {
        Button(action: action) {
            ChipLabel(title: titleKey, systemImage: appearance.systemImage, minimumHeight: minimumHeight)
                .foregroundStyle(Color(hex: appearance.foregroundHex))
                .background { fill }
                .overlay { border }
                .pratoGlass()
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: state)
        .accessibilityAddTraits(appearance.isSelected ? .isSelected : [])
        .accessibilityValue(accessibilityValue)
        .accessibilityHint(Text(LocalizedStringKey(appearance.voiceOverHint), bundle: .main))
    }

    @ViewBuilder
    private var fill: some View {
        if appearance.isFilled {
            Capsule().fill(PratoColor.accent)
        }
    }

    @ViewBuilder
    private var border: some View {
        if let borderHex = appearance.borderHex {
            Capsule().strokeBorder(Color(hex: borderHex), lineWidth: 1.5)
        }
    }

    private var accessibilityValue: Text {
        guard let voiceOverValue = appearance.voiceOverValue else { return Text(verbatim: "") }
        return Text(LocalizedStringKey(voiceOverValue), bundle: .main)
    }
}

/// The last chip of the grid ("+ Mais"), which opens the "Add food" sheet.
public struct MoreFoodChip: View {
    private let action: () -> Void

    @ScaledMetric(relativeTo: .subheadline) private var minimumHeight = FoodChipAppearance.minimumHeight

    public init(action: @escaping () -> Void) {
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            ChipLabel(title: "plate.foods.more", systemImage: "plus", minimumHeight: minimumHeight)
                .foregroundStyle(PratoColor.accent)
                .pratoGlass()
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }
}

private struct ChipLabel: View {
    let title: LocalizedStringKey
    let systemImage: String?
    let minimumHeight: CGFloat

    var body: some View {
        HStack(spacing: 6) {
            if let systemImage {
                Image(systemName: systemImage)
                    .accessibilityHidden(true)
            }
            Text(title, bundle: .main)
                .multilineTextAlignment(.leading)
        }
        .font(.subheadline.weight(.medium))
        .padding(.horizontal, 14)
        .padding(.vertical, 8)
        .frame(minHeight: minimumHeight)
    }
}

#Preview("States") {
    FoodChipGrid {
        FoodChip("Arroz", state: .selected) {}
        FoodChip("Feijão", state: .suggested) {}
        FoodChip("Frango grelhado", state: .unselected) {}
        FoodChip("Farofa", state: .problem) {}
        MoreFoodChip {}
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
