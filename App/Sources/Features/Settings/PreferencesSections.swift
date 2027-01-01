import DesignSystem
import SwiftUI

/// How the app behaves: speaking, sending photos and Apple Health. In Dev and QA, also Diagnostics (RN19).
struct PreferencesSections: View {
    let info: SettingsInfo
    let health: HealthSyncCoordinator?
    let environment: AppEnvironment

    @AppStorage(SpeechSettings.speakResultEntry) private var speakResult = SpeechSettings.speakResultDefault

    var body: some View {
        Section {
            Toggle("settings.speak", isOn: $speakResult)
                .tint(PratoColor.accent)
        } footer: {
            Text("settings.speak.footer")
        }
        if info.sendsPhotos {
            PhotoSendSection(footer: info.hasHome ? "settings.photo.footer" : "photo.permission.body")
        }
        if let health, HealthStatusSection.isVisible(health: health) {
            HealthStatusSection(health: health)
        }
        if !info.hasHome { numbers }
        if showsDiagnostics {
            DiagnosticsSection(
                health: health?.diagnostics(),
                meals: info.skipWeightEnabled ? info.mealCounts() : nil,
                addWeightUsed: info.skipWeightEnabled ? info.addWeightUsed() : nil,
                login: info.account?.counters,
                goal: info.goalCounters,
                home: info.homeCounters
            )
        }
    }

    /// With the home, "Sobre" says it.
    private var numbers: some View {
        Section {
            if info.sendsPhotos {
                Text("settings.about.analysis")
            } else {
                Text("settings.about \(info.catalogVersion)")
            }
            if info.skipWeightEnabled {
                Text("settings.about.photo")
            }
        }
        .font(.footnote)
        .foregroundStyle(PratoColor.textSecondary)
    }

    private var showsDiagnostics: Bool {
        DiagnosticsSection.isVisible(
            environment: environment,
            healthEnabled: health != nil,
            skipWeightEnabled: info.skipWeightEnabled,
            loginEnabled: info.account != nil,
            goalEnabled: info.goalCounters != nil,
            homeEnabled: info.homeCounters != nil
        )
    }
}
