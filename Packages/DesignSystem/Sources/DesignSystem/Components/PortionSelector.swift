#if canImport(SwiftUI)
import SwiftUI

/// Pouco · Normal · Bastante in a glass track; the accent pill slides to the chosen option.
/// VoiceOver sees one adjustable element ("Porção de arroz, Normal"; swipe up or down).
/// The titles are never cut: without room side by side (accessibility text sizes) the options stack.
public struct PortionSelector: View {
    @Binding private var selection: PortionOption
    private let accessibilityLabel: Text

    @Namespace private var pill
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var segmentHeight = PortionSelectorAppearance.segmentHeight

    /// - Parameter accessibilityLabel: for example "Porção de arroz" (the app knows the food name).
    public init(selection: Binding<PortionOption>, accessibilityLabel: Text) {
        _selection = selection
        self.accessibilityLabel = accessibilityLabel
    }

    public var body: some View {
        ViewThatFits(in: .horizontal) {
            track(HStackLayout(spacing: 2))
            track(VStackLayout(spacing: 2))
        }
        .sensoryFeedback(.selection, trigger: selection)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
        .accessibilityValue(Text(LocalizedStringKey(selection.titleKey), bundle: .main))
        .accessibilityHint(Text(LocalizedStringKey(PortionSelectorAppearance.hintKey), bundle: .main))
        .accessibilityAdjustableAction { direction in
            switch direction {
            case .increment: selection = selection.more
            case .decrement: selection = selection.less
            @unknown default: break
            }
        }
    }

    private func track(_ layout: some Layout) -> some View {
        let padding = PortionSelectorAppearance.trackPadding
        return layout {
            ForEach(PortionOption.allCases, id: \.self) { option in
                segment(option)
            }
        }
        .padding(padding)
        .pratoGlass(in: RoundedRectangle(cornerRadius: (segmentHeight + 2 * padding) / 2))
    }

    private func segment(_ option: PortionOption) -> some View {
        let appearance = PortionSelectorAppearance(isSelected: option == selection)
        return Button {
            withAnimation(reduceMotion ? .easeInOut(duration: 0.15) : .snappy(duration: 0.25)) {
                selection = option
            }
        } label: {
            Text(LocalizedStringKey(option.titleKey), bundle: .main)
                .font(.subheadline.weight(appearance.isSemibold ? .semibold : .regular))
                .foregroundStyle(Color(hex: appearance.foregroundHex))
                .lineLimit(1)
                .fixedSize()
                .padding(.horizontal, 12)
                .frame(maxWidth: .infinity, minHeight: segmentHeight)
                .background {
                    if appearance.isFilled { selectedPill }
                }
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
    }

    /// Slides between segments; with Reduce Motion it fades instead.
    @ViewBuilder
    private var selectedPill: some View {
        if reduceMotion {
            Capsule().fill(PratoColor.accent).transition(.opacity)
        } else {
            Capsule().fill(PratoColor.accent).matchedGeometryEffect(id: "pill", in: pill)
        }
    }
}

private struct PortionSelectorPreview: View {
    @State private var rice = PortionOption.normal
    @State private var beans = PortionOption.small
    @State private var chicken = PortionOption.large

    var body: some View {
        VStack(spacing: 12) {
            PortionSelector(selection: $rice, accessibilityLabel: Text(verbatim: "Rice portion"))
            PortionSelector(selection: $beans, accessibilityLabel: Text(verbatim: "Beans portion"))
            PortionSelector(selection: $chicken, accessibilityLabel: Text(verbatim: "Chicken portion"))
        }
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
    }
}

#Preview("Portion selector") {
    PortionSelectorPreview()
}

#Preview("Portion selector · AX3") {
    PortionSelectorPreview()
        .dynamicTypeSize(.accessibility3)
}

#Preview("Portion selector · grayscale") {
    PortionSelectorPreview()
        .grayscale(1)
}
#endif
