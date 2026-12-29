#if canImport(SwiftUI)
import SwiftUI

/// One answer of a question with a single choice: icon, title and an optional supporting text.
public struct ChoiceCard: View {
    private let systemImage: String
    private let title: Text
    private let message: Text?
    private let isSelected: Bool
    private let action: () -> Void

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .headline) private var iconSize = 28.0

    public init(
        systemImage: String,
        title: Text,
        message: Text? = nil,
        isSelected: Bool,
        action: @escaping () -> Void
    ) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.isSelected = isSelected
        self.action = action
    }

    private var appearance: ChoiceCardAppearance {
        ChoiceCardAppearance(
            isSelected: isSelected,
            hasMessage: message != nil,
            isAccessibilitySize: dynamicTypeSize.isAccessibilitySize
        )
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 16) {
                if appearance.showsIcon {
                    icon
                }
                texts
                checkmark
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: appearance.minimumHeight)
            .background(PratoColor.surfaceRaised, in: shape)
            .overlay { shape.strokeBorder(PratoColor.accent, lineWidth: appearance.borderWidth) }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .animation(.easeInOut(duration: 0.15), value: isSelected)
        .sensoryFeedback(.selection, trigger: isSelected) { _, isSelected in isSelected }
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: 24)
    }

    private var icon: some View {
        Image(systemName: systemImage)
            .font(.system(size: iconSize * 0.8))
            .foregroundStyle(PratoColor.accent)
            .frame(width: iconSize, height: iconSize)
            .accessibilityHidden(true)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 2) {
            title
                .font(.headline)
                .foregroundStyle(PratoColor.textPrimary)
            message?
                .font(.subheadline)
                .foregroundStyle(PratoColor.textSecondary)
        }
        .multilineTextAlignment(.leading)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    /// Always takes its room, so the text does not move when the card is selected.
    private var checkmark: some View {
        Image(systemName: "checkmark.circle.fill")
            .font(.system(size: dynamicTypeSize.isAccessibilitySize ? 32 : 22))
            .foregroundStyle(PratoColor.accent)
            .opacity(appearance.showsCheckmark ? 1 : 0)
            .accessibilityHidden(true)
    }
}
#endif
