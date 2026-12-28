import DesignSystem
import SwiftUI

/// "Apagar conta", with its confirmation and the warning when nothing was deleted (RN11).
struct AccountDeleteButton: View {
    @Bindable var deletion: AccountDeletion
    /// `false`: nothing was deleted.
    let onDelete: () async -> Bool

    var body: some View {
        Button(action: deletion.ask) {
            Text("account.delete").foregroundStyle(PratoColor.destructive)
        }
        .confirmationDialog(
            Text("account.delete.title"),
            isPresented: $deletion.isConfirming,
            titleVisibility: .visible
        ) {
            Button("account.delete", role: .destructive, action: delete)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.delete.message")
        }
        .alert(Text("account.delete.failed.title"), isPresented: $deletion.didFail) {
            Button("action.tryAgain", action: delete)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.delete.failed.body")
        }
    }

    private func delete() {
        Task { await deletion.confirm(onDelete) }
    }
}
