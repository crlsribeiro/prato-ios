import Observation

/// The steps of "Como chamar você" (RN17): edit a copy, save it, or keep the old name.
@MainActor
@Observable
final class AccountNameEditor {
    var isEditing = false
    var didFail = false
    var draft = ""

    func edit(current: String?) {
        draft = current ?? ""
        isEditing = true
    }

    /// Also "Tentar de novo", with the text already typed. `save` answers `false` when nothing changed.
    func save(_ save: (String) async -> Bool) async {
        didFail = await !save(draft)
    }
}
