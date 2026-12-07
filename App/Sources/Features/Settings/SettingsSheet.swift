import DesignSystem
import SwiftUI

/// Settings: "Speak result" and where the numbers come from. Apple Health joins in slice 2.
struct SettingsSheet: View {
    let catalogVersion: String

    @AppStorage(SpeechSettings.speakResultEntry) private var speakResult = SpeechSettings.speakResultDefault
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Toggle("settings.speak", isOn: $speakResult)
                        .tint(PratoColor.accent)
                } footer: {
                    Text("settings.speak.footer")
                }
                Section {
                    Text("settings.about \(catalogVersion)")
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
            }
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("action.ok") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
        .preferredColorScheme(.dark)
    }
}

#if DEBUG
#Preview("Settings") {
    Color.black.sheet(isPresented: .constant(true)) {
        SettingsSheet(catalogVersion: "TACO-4-2011+prato-1")
    }
}
#endif
