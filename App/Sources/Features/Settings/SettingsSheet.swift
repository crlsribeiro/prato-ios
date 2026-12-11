import DesignSystem
import SwiftUI

/// Settings: "Speak result", the Apple Health status (flag on, slice 2b), where the numbers come from
/// and, in Dev/QA with Apple Health on, the Diagnostics counters (RN19).
struct SettingsSheet: View {
    let catalogVersion: String
    var health: HealthSyncCoordinator?
    var environment: AppEnvironment = .current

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
                if let health, HealthStatusSection.isVisible(health: health) {
                    HealthStatusSection(health: health)
                }
                Section {
                    Text("settings.about \(catalogVersion)")
                        .font(.footnote)
                        .foregroundStyle(PratoColor.textSecondary)
                }
                if let health, DiagnosticsSection.isVisible(environment: environment, healthEnabled: true) {
                    DiagnosticsSection(diagnostics: health.diagnostics())
                }
            }
            // The 2c notice shows here while Settings covers the root screen.
            .healthBackfillNotice(health, hostedBySettings: true)
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("action.ok") { dismiss() }
                }
            }
        }
        .presentationDragIndicator(.visible)
        .onAppear { health?.isSettingsOpen = true }
        .onDisappear { health?.isSettingsOpen = false }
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
