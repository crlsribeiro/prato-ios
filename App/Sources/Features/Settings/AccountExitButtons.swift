import DesignSystem
import SwiftUI

/// "Sair" and "Apagar conta", each one with its confirmation.
struct AccountExitButtons: View {
    let deletion: AccountDeletion
    let deletionActions: AccountDeletionActions
    /// `false`: nothing changed, and the person can try again.
    let onSignOut: () async -> Bool

    @State private var confirmsSignOut = false
    /// Read when the person asks, so the text does not change under the finger.
    @State private var signOutMentionsAnswers = false
    @State private var signOutFailed = false

    var body: some View {
        signOutButton
        AccountDeleteButton(deletion: deletion, actions: deletionActions)
    }

    private var signOutButton: some View {
        Button {
            signOutMentionsAnswers = deletionActions.answersAreThere
            confirmsSignOut = true
        } label: {
            Text("account.signOut").foregroundStyle(PratoColor.accent)
        }
        .confirmationDialog(
            Text("account.signOut.title"),
            isPresented: $confirmsSignOut,
            titleVisibility: .visible
        ) {
            Button("account.signOut", role: .destructive, action: signOut)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text(LocalizedStringKey(AccountSectionModel.signOutMessageKey(mentionsAnswers: signOutMentionsAnswers)))
        }
        .alert(Text("account.signOut.failed.title"), isPresented: $signOutFailed) {
            Button("action.tryAgain", action: signOut)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.signOut.failed.body")
        }
    }

    private func signOut() {
        Task { signOutFailed = await !onSignOut() }
    }
}

extension AccountSession {
    /// `false`: still signed in, and `next` does not run.
    func signOut(then next: () -> Void) async -> Bool {
        guard await signOut() else { return false }
        next()
        return true
    }
}
