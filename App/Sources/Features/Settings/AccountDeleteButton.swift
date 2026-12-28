import DesignSystem
import SwiftUI

/// "Apagar conta", with its confirmation and the warning when nothing was deleted (RN11).
/// With meals saved, the confirmation has two ways out: only the account, or the account and the meals.
struct AccountDeleteButton: View {
    @Bindable var deletion: AccountDeletion
    let actions: AccountDeletionActions

    var body: some View {
        Button(action: ask) {
            Text("account.delete").foregroundStyle(PratoColor.destructive)
        }
        .confirmationDialog(
            Text("account.delete.title"),
            isPresented: $deletion.isConfirming,
            titleVisibility: .visible
        ) {
            if deletion.offer == .none {
                Button("account.delete", role: .destructive, action: deleteOnlyAccount)
            } else {
                Button("account.delete.onlyAccount", role: .destructive, action: deleteOnlyAccount)
                Button("account.delete.withMeals", role: .destructive, action: deleteAccountAndMeals)
            }
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text(LocalizedStringKey(deletion.offer.messageKey))
        }
        .alert(Text("account.delete.failed.title"), isPresented: $deletion.didFail) {
            Button("action.tryAgain", action: tryAgain)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.delete.failed.body")
        }
    }

    private func ask() {
        deletion.ask(offer: actions.offer())
    }

    private func deleteOnlyAccount() {
        Task { await deletion.deleteOnlyAccount(actions) }
    }

    private func deleteAccountAndMeals() {
        Task { await deletion.deleteAccountAndMeals(actions) }
    }

    private func tryAgain() {
        Task { await deletion.tryAgain(actions) }
    }
}
