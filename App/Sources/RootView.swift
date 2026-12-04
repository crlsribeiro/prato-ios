import DesignSystem
import SwiftUI

/// Temporary root screen. It proves the environment setup,
/// the design system tokens, localization and the glass modifier.
struct RootView: View {
    let environment: AppEnvironment

    var body: some View {
        ZStack {
            PratoColor.background.ignoresSafeArea()

            VStack(spacing: 16) {
                Image(systemName: "fork.knife")
                    .font(.system(size: 56, weight: .thin))
                    .foregroundStyle(PratoColor.accent)
                    .accessibilityHidden(true)

                Text(verbatim: "PRATO")
                    .font(.system(.title, design: .serif, weight: .semibold))
                    .tracking(4)
                    .foregroundStyle(PratoColor.textPrimary)

                Text("root.tagline")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }

            if let badge = environment.badgeTitle {
                Text(verbatim: badge)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .pratoGlass()
                    .frame(maxHeight: .infinity, alignment: .top)
                    .padding(.top, 8)
                    .accessibilityLabel(Text("root.environment \(badge)"))
            }
        }
    }
}

#Preview("Dev") {
    RootView(environment: .dev)
}

#Preview("Prod") {
    RootView(environment: .prod)
}
