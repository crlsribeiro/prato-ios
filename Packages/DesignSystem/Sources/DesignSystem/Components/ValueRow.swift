#if canImport(SwiftUI)
import SwiftUI

/// A label and its value, side by side: in one line when both fit, or each one wrapping in its half. At accessibility text sizes, one above the other.
public struct ValueRow: View {
    private let title: Text
    private let value: Text
    private let spokenValue: Text?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    /// - Parameter spokenValue: what VoiceOver reads when it is not the same ("cerca de 1.930 calorias").
    public init(title: Text, value: Text, spokenValue: Text? = nil) {
        self.title = title
        self.value = value
        self.spokenValue = spokenValue
    }

    public var body: some View {
        Group {
            if dynamicTypeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: 4) {
                    label
                    number
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .firstTextBaseline, spacing: 0) {
                        label
                        Spacer(minLength: 12)
                        number
                    }
                    .lineLimit(1)
                    HStack(alignment: .firstTextBaseline, spacing: 12) {
                        label
                            .frame(maxWidth: .infinity, alignment: .leading)
                        number
                            .multilineTextAlignment(.trailing)
                    }
                }
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(title)
        .accessibilityValue(spokenValue ?? value)
    }

    private var label: some View {
        title
            .font(.body)
            .foregroundStyle(PratoColor.textSecondary)
    }

    private var number: some View {
        value
            .font(.headline)
            .foregroundStyle(PratoColor.textPrimary)
    }
}
#endif
