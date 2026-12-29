import DesignSystem
import SwiftUI

/// "Como calculamos": the formula, the limits and the sources. The same for everyone, without any answer of
/// the person. Only the links need the internet.
struct HowSheet: View {
    /// Title and body of each part, in the order of the screen.
    static let sections = ["resting", "routine", "goal", "noGoal", "bmi", "water", "margin"]
    static let sources = [
        ("mifflin", "https://pubmed.ncbi.nlm.nih.gov/2305711/"),
        ("frankenfield", "https://pubmed.ncbi.nlm.nih.gov/23631843/"),
        ("wahrlich", "https://pubmed.ncbi.nlm.nih.gov/28089617/"),
        ("efsa", "https://doi.org/10.2903/j.efsa.2010.1459"),
        ("cdc", "https://www.cdc.gov/bmi/adult-calculator/bmi-categories.html"),
        ("lipschitz", "https://scielo.br/j/rbgg/a/qXgVGH3dqzw6cK36qM4RBCD/?lang=en")
    ]

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    Text("how.intro")
                    ForEach(Self.sections, id: \.self) { section in
                        VStack(alignment: .leading, spacing: 6) {
                            heading("how.\(section).title")
                            Text(LocalizedStringKey("how.\(section).body" as String))
                                .foregroundStyle(PratoColor.textSecondary)
                        }
                    }
                    VStack(alignment: .leading, spacing: 0) {
                        heading("how.sources.title")
                        ForEach(Self.sources, id: \.0, content: link)
                    }
                }
                .font(.body)
                .foregroundStyle(PratoColor.textPrimary)
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
            }
            .background { PratoColor.background.ignoresSafeArea() }
            .navigationTitle(Text("how.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("action.ok") { dismiss() }
                }
            }
        }
        .tint(PratoColor.accent)
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }

    private func heading(_ key: String) -> some View {
        Text(LocalizedStringKey(key))
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder
    private func link(name: String, address: String) -> some View {
        if let url = URL(string: address) {
            Link(destination: url) {
                Text(LocalizedStringKey("how.source.\(name)" as String))
                    .underline()
                    .foregroundStyle(PratoColor.accent)
                    .multilineTextAlignment(.leading)
                    .padding(.vertical, 10)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
        }
    }
}

#if DEBUG
#Preview("How we calculate") { HowSheet() }
#Preview("How we calculate, AX5") { HowSheet().dynamicTypeSize(.accessibility5) }
#endif
