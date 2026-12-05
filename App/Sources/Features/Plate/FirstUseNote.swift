import DesignSystem
import SwiftUI

/// Shown once, on the first result (RN20): the numbers are estimates and Prato is not a medical app.
struct FirstUseNote: View {
    let onDismiss: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "info.circle")
                .foregroundStyle(PratoColor.textSecondary)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 8) {
                Text("disclaimer.firstUse")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Button(action: onDismiss) {
                    Text("disclaimer.ok")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(PratoColor.accent)
                        .frame(minHeight: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal, 14)
        .padding(.top, 14)
        .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .contain)
    }
}
