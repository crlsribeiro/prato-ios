import Core
import DesignSystem
import SwiftUI

/// Local counters, read only (RN19): Apple Health (slice 2) and meals by confidence (slice 3).
/// Dev and QA builds only; nothing is sent anywhere.
struct DiagnosticsSection: View {
    /// `nil` with the `healthKitSync` flag off.
    var health: HealthDiagnostics?
    /// `nil` with the `skipWeight` flag off.
    var meals: MealCounts?
    /// 3b: "Adicionar peso usado"; `nil` with the `skipWeight` flag off.
    var addWeightUsed: Int?

    static func isVisible(environment: AppEnvironment, healthEnabled: Bool, skipWeightEnabled: Bool = false) -> Bool {
        (healthEnabled || skipWeightEnabled) && environment != .prod
    }

    var body: some View {
        Section {
            if let meals {
                row("settings.diagnostics.weighedMeals", meals.weighed)
                row("settings.diagnostics.photoMeals", meals.photo)
            }
            if let addWeightUsed {
                row("settings.diagnostics.addWeightUsed", addWeightUsed)
            }
            if let health {
                row("settings.diagnostics.granted", health.counters.granted)
                row("settings.diagnostics.denied", health.counters.denied)
                row("settings.diagnostics.written", health.counters.written)
                row("settings.diagnostics.writeFailed", health.counters.writeFailed)
                row("settings.diagnostics.deleted", health.counters.deleted)
                row("settings.diagnostics.backfilled", health.counters.backfilled)
                row("settings.diagnostics.pending", health.pendingNow)
            }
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
