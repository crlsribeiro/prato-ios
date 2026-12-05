#if canImport(SwiftUI)
import SwiftUI

/// Glass card for a missing permission or an unavailable resource:
/// icon, title, text, one main action and an optional secondary one.
public struct PermissionCard: View {
    public struct Action {
        let titleKey: LocalizedStringKey
        let handler: () -> Void

        public init(_ titleKey: LocalizedStringKey, handler: @escaping () -> Void) {
            self.titleKey = titleKey
            self.handler = handler
        }
    }

    private let systemImage: String
    private let title: Text
    private let message: Text
    private let primary: Action
    private let secondary: Action?

    @ScaledMetric(relativeTo: .largeTitle) private var iconSize = 40.0

    public init(systemImage: String, title: Text, message: Text, primary: Action, secondary: Action? = nil) {
        self.systemImage = systemImage
        self.title = title
        self.message = message
        self.primary = primary
        self.secondary = secondary
    }

    public var body: some View {
        VStack(spacing: 16) {
            Image(systemName: systemImage)
                .font(.system(size: iconSize, weight: .regular))
                .foregroundStyle(PratoColor.textSecondary)
                .accessibilityHidden(true)

            VStack(spacing: 8) {
                title
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(PratoColor.textPrimary)
                    .accessibilityAddTraits(.isHeader)
                message
                    .font(.body)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)

            VStack(spacing: 4) {
                PrimaryActionButton(primary.titleKey, action: primary.handler)
                if let secondary {
                    Button(action: secondary.handler) {
                        Text(secondary.titleKey, bundle: .main)
                            .font(.headline)
                            .foregroundStyle(PratoColor.accent)
                            .multilineTextAlignment(.center)
                            .frame(maxWidth: .infinity, minHeight: 44)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .padding(24)
        .frame(maxWidth: 420)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 28))
        .accessibilityElement(children: .contain)
    }
}

#Preview("Camera denied") {
    PermissionCard(
        systemImage: "video.slash",
        title: Text(verbatim: "O Prato precisa da câmera para ver seu prato."),
        message: Text(verbatim: "A foto fica só no seu iPhone."),
        primary: .init("Abrir Ajustes") {},
        secondary: .init("Escolher da galeria") {}
    )
    .padding()
    .frame(maxHeight: .infinity)
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}

#Preview("Accessibility XXXL") {
    ScrollView {
        PermissionCard(
            systemImage: "camera.badge.ellipsis",
            title: Text(verbatim: "A câmera não abriu."),
            message: Text(verbatim: "Feche outros apps que usam a câmera ou escolha uma foto da galeria."),
            primary: .init("Escolher da galeria") {},
            secondary: .init("Tentar de novo") {}
        )
        .padding()
    }
    .background(PratoColor.background)
    .dynamicTypeSize(.accessibility3)
    .preferredColorScheme(.dark)
}
#endif
