import Core
import DesignSystem
import SwiftUI

/// Local Apple Health counters, read only (RN19). Dev and QA builds only; nothing is sent anywhere.
struct DiagnosticsSection: View {
    let diagnostics: HealthDiagnostics

    static func isVisible(environment: AppEnvironment, healthEnabled: Bool) -> Bool {
        healthEnabled && environment != .prod
    }

    var body: some View {
        Section {
            row("settings.diagnostics.granted", diagnostics.counters.granted)
            row("settings.diagnostics.denied", diagnostics.counters.denied)
            row("settings.diagnostics.written", diagnostics.counters.written)
            row("settings.diagnostics.writeFailed", diagnostics.counters.writeFailed)
            row("settings.diagnostics.deleted", diagnostics.counters.deleted)
            row("settings.diagnostics.backfilled", diagnostics.counters.backfilled)
            row("settings.diagnostics.pending", diagnostics.pendingNow)
        } header: {
            Text("settings.diagnostics")
        } footer: {
            Text("settings.diagnostics.footer")
        }
    }

    private func row(_ titleKey: LocalizedStringKey, _ value: Int) -> some View {
        LabeledContent {
            Text(value, format: .number)
                .monospacedDigit()
                .foregroundStyle(PratoColor.textSecondary)
        } label: {
            Text(titleKey)
        }
    }
}
