import Core
import DesignSystem
import SwiftUI

/// Why the login failed and "Tentar de novo", in the place of the benefit line: no alert, and the
/// buttons do not move (RN8).
struct LoginErrorNotice: View {
    let failure: LoginFailure
    let onRetry: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Image(systemName: failure.iconName)
                    .foregroundStyle(PratoColor.warning)
                    .accessibilityHidden(true)
                Text(LocalizedStringKey(failure.messageKey))
                    .foregroundStyle(PratoColor.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .font(.subheadline)
            Button(action: onRetry) {
                Text("action.tryAgain")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .multilineTextAlignment(.leading)
        .padding(.horizontal, 16)
        .padding(.top, 14)
        .padding(.bottom, 4)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
    }
}

#if DEBUG
#Preview("Sem internet") {
    LoginErrorNotice(failure: .offline) {}
        .padding(24)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}
#endif
