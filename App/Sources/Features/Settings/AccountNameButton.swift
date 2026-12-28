import DesignSystem
import SwiftUI

/// "Como chamar você": a system alert with one field, the shortest path to change the name (RN17).
struct AccountNameButton: View {
    let name: String?
    /// `false`: the old name stays.
    let onRename: (String) async -> Bool

    @State private var editor = AccountNameEditor()

    var body: some View {
        Button {
            editor.edit(current: name)
        } label: {
            Text("account.name").foregroundStyle(PratoColor.accent)
        }
        .alert(Text("account.name.title"), isPresented: $editor.isEditing) {
            TextField("account.name.placeholder", text: $editor.draft)
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
            Button("account.name.save", action: save)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.name.message")
        }
        .alert(Text("account.name.failed.title"), isPresented: $editor.didFail) {
            Button("action.tryAgain", action: save)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.name.failed.body")
        }
    }

    private func save() {
        Task { await editor.save(onRename) }
    }
}
