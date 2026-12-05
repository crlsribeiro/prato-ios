#if canImport(SwiftUI)
import SwiftUI

/// Chips that flow left to right and wrap to new lines.
/// At accessibility text sizes each chip gets its own line.
public struct FoodChipGrid<Content: View>: View {
    private let spacing: CGFloat
    private let content: Content

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(spacing: CGFloat = 8, @ViewBuilder content: () -> Content) {
        self.spacing = spacing
        self.content = content()
    }

    public var body: some View {
        FlowLayout(spacing: spacing, singleColumn: dynamicTypeSize.isAccessibilitySize) {
            content
        }
    }
}

/// Flow `Layout` used by `FoodChipGrid`. The line-breaking math is in `FlowLayoutEngine`.
public struct FlowLayout: Layout {
    public var spacing: CGFloat
    public var singleColumn: Bool

    public init(spacing: CGFloat = 8, singleColumn: Bool = false) {
        self.spacing = spacing
        self.singleColumn = singleColumn
    }

    public func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        arrange(subviews, maxWidth: proposal.width).size
    }

    public func placeSubviews(
        in bounds: CGRect,
        proposal: ProposedViewSize,
        subviews: Subviews,
        cache: inout ()
    ) {
        let result = arrange(subviews, maxWidth: bounds.width)
        for (subview, frame) in zip(subviews, result.frames) {
            subview.place(
                at: CGPoint(x: bounds.minX + frame.minX, y: bounds.minY + frame.minY),
                proposal: ProposedViewSize(width: frame.width, height: frame.height)
            )
        }
    }

    private func arrange(_ subviews: Subviews, maxWidth: CGFloat?) -> FlowLayoutEngine.Result {
        let sizes = subviews.map { subview in
            let ideal = subview.sizeThatFits(.unspecified)
            guard let maxWidth, ideal.width > maxWidth else { return ideal }
            // Too wide for a line: let the text wrap inside the available width.
            return subview.sizeThatFits(ProposedViewSize(width: maxWidth, height: nil))
        }
        return FlowLayoutEngine.arrange(sizes, maxWidth: maxWidth, spacing: spacing, singleColumn: singleColumn)
    }
}

#Preview("Accessibility XXXL") {
    ScrollView {
        FoodChipGrid {
            FoodChip("Arroz", state: .selected) {}
            FoodChip("Feijão carioca", state: .unselected) {}
            FoodChip("Carne bovina", state: .unselected) {}
            MoreFoodChip {}
        }
        .padding()
    }
    .background(PratoColor.background)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}
#endif
