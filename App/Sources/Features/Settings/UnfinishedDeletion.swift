import Core
import SwiftUI

/// The app closed in the middle of a deletion. It asks before going on, never by itself: an old mark, or one
/// that came in a backup, must not delete meals that nobody asked to delete (G9).
@MainActor
@Observable
final class UnfinishedDeletion {
    var isAsking = false
    let deletion = AccountDeletion(isResuming: true)

    /// Read only at launch: a deletion that is running now is not unfinished.
    @ObservationIgnored private var scope: DeletionScope?
    @ObservationIgnored private let marker: DeletionMarker?

    init(marker: DeletionMarker?) {
        self.marker = marker
        scope = marker?.scope
    }

    /// Waits for the Keychain, to finish with the account that is there. Settings would cover the question.
    func askIfNeeded(_ session: AccountSession?) {
        guard scope != nil, let session, !session.isSettingsOpen else { return }
        switch session.state {
        case .loading, .signingIn: return
        case .signedOut, .signedIn, .failed: isAsking = true
        }
    }

    /// "Manter o que ficou". Deletes nothing and does not ask again.
    func keep() {
        scope = nil
        marker?.scope = nil
    }

    /// "Terminar de apagar": the same steps. What already left is not a failure.
    func finish(_ actions: AccountDeletionActions) async {
        guard let scope else { return }
        self.scope = nil
        switch scope {
        case .account: await deletion.deleteOnlyAccount(actions)
        case .accountAndMeals: await deletion.deleteAccountAndMeals(actions)
        }
    }
}

private struct UnfinishedDeletionQuestion: ViewModifier {
    @Bindable var unfinished: UnfinishedDeletion
    let actions: AccountDeletionActions

    func body(content: Content) -> some View {
        @Bindable var deletion = unfinished.deletion
        content
            .alert(Text("account.unfinished.title"), isPresented: $unfinished.isAsking) {
                Button("account.unfinished.finish", role: .destructive) {
                    Task { await unfinished.finish(actions) }
                }
                Button("account.unfinished.keep", role: .cancel, action: unfinished.keep)
            } message: {
                Text("account.unfinished.body")
            }
            .accountDeletionFailedAlert(deletion, actions: actions)
            // Only when something is still left.
            .sheet(isPresented: $deletion.showsNextStep) {
                AccountDeletedSheet(model: deletion.summary) { deletion.tryAnswersAgain(actions) }
            }
    }
}

extension View {
    /// Nothing without an account (`login` flag off).
    @ViewBuilder
    func unfinishedDeletionQuestion(
        _ unfinished: UnfinishedDeletion,
        actions: AccountDeletionActions?
    ) -> some View {
        if let actions {
            modifier(UnfinishedDeletionQuestion(unfinished: unfinished, actions: actions))
        } else {
            self
        }
    }
}
