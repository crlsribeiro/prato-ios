#if canImport(SwiftUI)
import SwiftUI

/// Full-width accent capsule for the one main action of a screen ("Informar peso", "Confirmar").
/// Disable it with `.disabled(_:)`: it turns into a raised surface with secondary text.
public struct PrimaryActionButton: View {
    private let titleKey: LocalizedStringKey
    private let systemImage: String?
    private let action: () -> Void

    public init(_ titleKey: LocalizedStringKey, systemImage: String? = nil, action: @escaping () -> Void) {
        self.titleKey = titleKey
        self.systemImage = systemImage
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if let systemImage {
                    Image(systemName: systemImage)
                        .accessibilityHidden(true)
                }
                Text(titleKey, bundle: .main)
                    .multilineTextAlignment(.center)
            }
        }
        .buttonStyle(PrimaryActionButtonStyle())
    }
}

/// Button style behind `PrimaryActionButton`, also usable on any `Button`.
public struct PrimaryActionButtonStyle: ButtonStyle {
    public init() {}

    public func makeBody(configuration: Configuration) -> some View {
        PrimaryActionButtonBody(configuration: configuration)
    }
}

private struct PrimaryActionButtonBody: View {
    let configuration: ButtonStyleConfiguration

    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .headline) private var minimumHeight = PrimaryActionAppearance.minimumHeight

    var body: some View {
        let appearance = PrimaryActionAppearance(isEnabled: isEnabled)
        configuration.label
            .font(.headline)
            .foregroundStyle(Color(hex: appearance.foregroundHex))
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity, minHeight: minimumHeight)
            .background(Color(hex: appearance.backgroundHex), in: Capsule())
            .contentShape(Capsule())
            .scaleEffect(PrimaryActionAppearance.scale(isPressed: configuration.isPressed, reduceMotion: reduceMotion))
            .opacity(configuration.isPressed ? 0.9 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

#Preview("Enabled and disabled") {
    VStack(spacing: 16) {
        PrimaryActionButton("plate.cta.enterWeight", systemImage: "scalemass") {}
        PrimaryActionButton("plate.cta.chooseFirst") {}
            .disabled(true)
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility XXXL") {
    PrimaryActionButton("plate.cta.confirm") {}
        .padding()
        .background(PratoColor.background)
        .dynamicTypeSize(.accessibility3)
        .preferredColorScheme(.dark)
}
#endif
