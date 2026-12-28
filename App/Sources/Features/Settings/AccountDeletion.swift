import Observation

/// The steps of "Apagar conta": ask, delete, then show what is left to do at Apple.
/// Lives in Settings, because the account rows leave the screen as soon as the account is gone.
@MainActor
@Observable
final class AccountDeletion {
    var isConfirming = false
    var didFail = false
    /// "Conta apagada do Prato", with the step that only the person can do (RN12).
    var showsNextStep = false

    @ObservationIgnored private var isDeleting = false

    func ask() {
        isConfirming = true
    }

    /// Also "Tentar de novo". `delete` answers `false` when nothing was deleted.
    func confirm(_ delete: () async -> Bool) async {
        guard !isDeleting else { return }
        isDeleting = true
        defer { isDeleting = false }
        if await delete() {
            showsNextStep = true
        } else {
            didFail = true
        }
    }
}
