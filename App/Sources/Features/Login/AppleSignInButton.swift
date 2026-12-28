import AuthenticationServices
import SwiftUI

/// The official Apple button (white capsule, system title). SwiftUI's own button makes the request by
/// itself; this one only calls `action`, so "Try Again" uses the same path (L3).
/// `.disabled` stops the taps without changing how it looks, as Apple asks.
struct AppleSignInButton: UIViewRepresentable {
    static let maxWidth: CGFloat = 375

    var height: CGFloat = 56
    let action: () -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(action: action)
    }

    func makeUIView(context: Context) -> ASAuthorizationAppleIDButton {
        let button = ASAuthorizationAppleIDButton(type: .signIn, style: .white)
        button.addTarget(context.coordinator, action: #selector(Coordinator.tapped), for: .touchUpInside)
        return button
    }

    func updateUIView(_ button: ASAuthorizationAppleIDButton, context: Context) {
        context.coordinator.action = action
        button.cornerRadius = height / 2
        button.isUserInteractionEnabled = context.environment.isEnabled
    }

    func sizeThatFits(
        _ proposal: ProposedViewSize,
        uiView: ASAuthorizationAppleIDButton,
        context: Context
    ) -> CGSize? {
        CGSize(width: Self.width(proposed: proposal.width), height: height)
    }

    static func width(proposed: CGFloat?) -> CGFloat {
        min(proposed ?? maxWidth, maxWidth)
    }

    @MainActor
    final class Coordinator: NSObject {
        var action: () -> Void

        init(action: @escaping () -> Void) {
            self.action = action
        }

        @objc func tapped() {
            action()
        }
    }
}

#if DEBUG
#Preview("Apple button") {
    AppleSignInButton(action: {})
        .padding(20)
        .preferredColorScheme(.dark)
}
#endif
