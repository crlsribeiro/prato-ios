#if canImport(SwiftUI)
import SwiftUI

/// One macronutrient: value on top ("38 g", "~38 g" for estimates) and its name below.
/// At accessibility text sizes it becomes a row: name on the left, value on the right.
public struct MacroTile: View {
    private let kind: MacroKind
    private let grams: Int
    private let isApproximate: Bool

    @Environment(\.locale) private var locale
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    public init(_ kind: MacroKind, grams: Int, isApproximate: Bool) {
        self.kind = kind
        self.grams = grams
        self.isApproximate = isApproximate
    }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                HStack {
                    title
                    Spacer(minLength: 12)
                    value
                }
                .padding(.horizontal, 16)
            } else {
                VStack(spacing: 4) {
                    value
                    title
                }
                .frame(maxWidth: .infinity)
            }
        }
        .padding(.vertical, 12)
        .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(LocalizedStringKey(kind.titleKey), bundle: .main))
        .accessibilityValue(accessibilityValue)
    }

    private var value: some View {
        Text(verbatim: MacroKind.valueText(grams: grams, isApproximate: isApproximate, locale: locale))
            .font(.title3.weight(.semibold))
            .foregroundStyle(PratoColor.textPrimary)
            .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(grams)))
    }

    private var title: some View {
        Text(LocalizedStringKey(kind.titleKey), bundle: .main)
            .font(.footnote)
            .foregroundStyle(PratoColor.textSecondary)
    }

    private var accessibilityValue: Text {
        isApproximate
            ? Text("macro.a11y.approximate \(grams)", bundle: .main)
            : Text("macro.a11y.exact \(grams)", bundle: .main)
    }
}

/// Protein, carbs and fat side by side; stacked at accessibility text sizes.
public struct MacroTileStack: View {
    private let protein: Int
    private let carbs: Int
    private let fat: Int
    private let isApproximate: Bool

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(protein: Int, carbs: Int, fat: Int, isApproximate: Bool) {
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.isApproximate = isApproximate
    }

    public var body: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: 8))
            : AnyLayout(HStackLayout(spacing: 8))
        layout {
            MacroTile(.protein, grams: protein, isApproximate: isApproximate)
            MacroTile(.carbs, grams: carbs, isApproximate: isApproximate)
            MacroTile(.fat, grams: fat, isApproximate: isApproximate)
        }
    }
}

#Preview("Weighed and photo") {
    VStack(spacing: 16) {
        MacroTileStack(protein: 38, carbs: 72, fat: 21, isApproximate: false)
        MacroTileStack(protein: 38, carbs: 72, fat: 21, isApproximate: true)
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility XXXL") {
    MacroTileStack(protein: 38, carbs: 72, fat: 21, isApproximate: true)
        .padding()
        .background(PratoColor.background)
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}
#endif
