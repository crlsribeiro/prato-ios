import Core
import DesignSystem
import SwiftUI

/// The whole table, with a search: "Faltou algo" and the emergency exit "Escolher da lista".
struct FoodSearchSheet: View {
    let foods: [TableFood]
    let language: FoodLanguage
    let onPick: (TableFood) -> Void

    @State private var query = ""
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let results = FoodSearch.results(query, in: foods, language: language)
        NavigationStack {
            List(results) { food in
                Button {
                    onPick(food)
                    dismiss()
                } label: {
                    Text(verbatim: food.name(in: language))
                        .foregroundStyle(PratoColor.textPrimary)
                        .frame(maxWidth: .infinity, minHeight: 32, alignment: .leading)
                        .contentShape(Rectangle())
                }
            }
            .overlay {
                if results.isEmpty { ContentUnavailableView.search(text: query) }
            }
            .searchable(
                text: $query,
                placement: .navigationBarDrawer(displayMode: .always),
                prompt: Text("photo.list.search")
            )
            .navigationTitle(Text("photo.list.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("action.cancel") { dismiss() }
                }
            }
        }
        .tint(PratoColor.accent)
        .preferredColorScheme(.dark)
    }
}

enum FoodSearch {
    /// The foods with every word of the search, in any order and without minding accents, in alphabetical order.
    static func results(_ query: String, in foods: [TableFood], language: FoodLanguage) -> [TableFood] {
        let words = query.split(separator: " ")
        return foods
            .map { (food: $0, name: $0.name(in: language)) }
            .filter { item in words.allSatisfy { item.name.localizedStandardContains($0) } }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
            .map(\.food)
    }
}
