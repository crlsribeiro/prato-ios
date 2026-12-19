import Core
import DesignSystem
import SwiftUI
import TipKit

/// "Quanto de cada": one row per chosen food with Pouco · Normal · Bastante, only in the photo-only
/// result (design decision 3). Changing a portion recalculates the range without speaking (RN6, RN11).
struct PortionSection: View {
    let viewModel: PlateViewModel
    let tip: PortionTip

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("plate.portions.title")
                .font(.headline)
                .accessibilityAddTraits(.isHeader)
            TipView(tip)
                .tipBackground(PratoColor.surfaceRaised)
            VStack(spacing: 8) {
                ForEach(viewModel.portionFoods) { food in
                    row(food)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func row(_ food: Food) -> some View {
        PortionRow(
            name: Text(LocalizedStringKey(food.nameKey)),
            selection: portion(of: food.id),
            accessibilityLabel: Text("plate.portion.a11y.label \(Self.localizedName(food))")
        )
    }

    private func portion(of id: FoodID) -> Binding<PortionOption> {
        Binding(
            get: { (viewModel.portion(of: id) ?? .normal).option },
            set: { option in
                tip.invalidate(reason: .actionPerformed)
                viewModel.setPortion(Portion(option), for: id)
            }
        )
    }

    private static func localizedName(_ food: Food) -> String {
        Bundle.main.localizedString(forKey: food.nameKey, value: nil, table: "Localizable")
    }
}

struct PortionRow: View {
    let name: Text
    @Binding var selection: PortionOption
    let accessibilityLabel: Text

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        let isLarge = dynamicTypeSize.isAccessibilitySize
        let layout = isLarge
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        return layout {
            name
                .font(.body)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: isLarge ? .infinity : nil, alignment: .leading)
                .accessibilityHidden(true)
            if !isLarge { Spacer(minLength: 0) }
            PortionSelector(selection: $selection, accessibilityLabel: accessibilityLabel)
                .frame(maxWidth: isLarge ? .infinity : 260)
        }
        .padding(.leading, 14)
        .padding(.trailing, 6)
        .padding(.vertical, 6)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
    }
}

/// First photo-only result: why the range uses typical portions and where to adjust them.
/// Invalidated when closed or when any selector is touched.
struct PortionTip: Tip {
    var title: Text {
        Text("plate.portion.tip")
    }

    var image: Image? {
        Image(systemName: "hand.tap")
    }

    var options: [Option] {
        MaxDisplayCount(1)
    }
}

extension PlateViewModel {
    /// The foods of "Quanto de cada", in the order the chips were chosen.
    var portionFoods: [Food] {
        items.compactMap { environment.catalog.food($0.foodID) }
    }
}

extension Portion {
    /// The design system mirror (it does not depend on Core).
    var option: PortionOption {
        switch self {
        case .small: .small
        case .normal: .normal
        case .large: .large
        }
    }

    init(_ option: PortionOption) {
        switch option {
        case .small: self = .small
        case .normal: self = .normal
        case .large: self = .large
        }
    }
}
