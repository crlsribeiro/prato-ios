import Core
import DesignSystem
import SwiftUI

/// "Adicionar ao prato": the full list by group. Tapping a food adds it and closes the sheet.
struct AddFoodSheet: View {
    let foodsInGroup: (FoodGroup) -> [Food]
    let isSelected: (FoodID) -> Bool
    let onPick: (FoodID) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Text("addFood.title")
                    .font(.title3.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                ForEach(FoodGroup.allCases, id: \.self) { group in
                    section(group)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
            .foregroundStyle(PratoColor.textPrimary)
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(.ultraThinMaterial)
    }

    @ViewBuilder
    private func section(_ group: FoodGroup) -> some View {
        let foods = foodsInGroup(group)
        if !foods.isEmpty {
            VStack(alignment: .leading, spacing: 10) {
                Text(LocalizedStringKey(Self.titleKey(for: group)))
                    .font(.headline)
                    .foregroundStyle(PratoColor.textSecondary)
                    .accessibilityAddTraits(.isHeader)
                FoodChipGrid {
                    ForEach(foods) { food in
                        FoodChip(
                            LocalizedStringKey(food.nameKey),
                            state: isSelected(food.id) ? .selected : .unselected
                        ) {
                            onPick(food.id)
                            dismiss()
                        }
                    }
                }
            }
        }
    }

    static func titleKey(for group: FoodGroup) -> String {
        "addFood.group.\(group.rawValue)"
    }
}
