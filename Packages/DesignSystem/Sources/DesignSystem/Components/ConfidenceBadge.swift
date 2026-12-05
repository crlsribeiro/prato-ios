#if canImport(SwiftUI)
import SwiftUI

/// Capsule that says how sure the number is: filled "Com peso real" or outlined "Estimativa pela foto".
/// The compact size (day list) is just a colored icon and a short text.
public struct ConfidenceBadge: View {
    private let appearance: ConfidenceBadgeAppearance
    private let size: ConfidenceBadgeSize

    public init(_ level: ConfidenceLevel, size: ConfidenceBadgeSize = .regular) {
        appearance = ConfidenceBadgeAppearance(level: level, size: size)
        self.size = size
    }

    public var body: some View {
        Label {
            Text(LocalizedStringKey(appearance.titleKey), bundle: .main)
                .foregroundStyle(Color(hex: appearance.foregroundHex))
        } icon: {
            Image(systemName: appearance.systemImage)
                .foregroundStyle(Color(hex: appearance.iconHex))
                .accessibilityHidden(true)
        }
        .font(size == .regular ? .subheadline.weight(.semibold) : .caption.weight(.semibold))
        .padding(.horizontal, appearance.hasCapsule ? 12 : 0)
        .padding(.vertical, appearance.hasCapsule ? 6 : 0)
        .background { capsule }
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var capsule: some View {
        if appearance.isFilled {
            Capsule().fill(PratoColor.accent)
        } else if appearance.hasCapsule {
            Capsule().strokeBorder(PratoColor.textSecondary, lineWidth: 1)
        }
    }
}

#Preview("Levels and sizes") {
    VStack(spacing: 16) {
        ConfidenceBadge(.weighed)
        ConfidenceBadge(.photo)
        ConfidenceBadge(.weighed, size: .compact)
        ConfidenceBadge(.photo, size: .compact)
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Grayscale") {
    HStack(spacing: 16) {
        ConfidenceBadge(.weighed)
        ConfidenceBadge(.photo)
    }
    .padding()
    .background(PratoColor.background)
    .grayscale(1)
    .preferredColorScheme(.dark)
}
#endif
