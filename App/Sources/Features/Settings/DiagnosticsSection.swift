import Core
import DesignSystem
import SwiftUI

/// Local counters, read only (RN19): Apple Health (slice 2), meals by confidence (slice 3), the login, the
/// questionnaire and the home.
/// Dev and QA builds only; nothing is sent anywhere.
struct DiagnosticsSection: View {
    /// `nil` with the `healthKitSync` flag off.
    var health: HealthDiagnostics?
    /// `nil` with the `skipWeight` flag off.
    var meals: MealCounts?
    /// 3b: "Adicionar peso usado"; `nil` with the `skipWeight` flag off.
    var addWeightUsed: Int?
    /// `nil` with the `login` flag off.
    var login: LoginCounters?
    /// `nil` with the `dailyGoal` flag off.
    var goal: GoalCounters?
    /// `nil` with the `home` flag off.
    var home: HomeCounters?

    static let homeRows: [(titleKey: String, event: HomeCounters.Event)] = [
        ("settings.diagnostics.home.opened", .opened),
        ("settings.diagnostics.home.camera", .camera)
    ]

    /// Only how many times: never an answer, the goal or why there is none (RN35).
    static let goalRows: [(titleKey: String, event: GoalCounters.Event)] = [
        ("settings.diagnostics.goal.seen", .seen),
        ("settings.diagnostics.goal.completed", .completed),
        ("settings.diagnostics.goal.skipped", .skipped)
    ]

    /// In the order of the design: from the entry to the end of the account.
    static let loginRows: [(titleKey: String, counter: KeyPath<LoginCounters, Int> & Sendable)] = [
        ("settings.diagnostics.login.seen", \.seen),
        ("settings.diagnostics.login.signedIn", \.signedIn),
        ("settings.diagnostics.login.skipped", \.skipped),
        ("settings.diagnostics.login.canceled", \.canceled),
        ("settings.diagnostics.login.failed", \.failed),
        ("settings.diagnostics.login.signedOut", \.signedOut),
        ("settings.diagnostics.login.deleted", \.deleted)
    ]

    static func isVisible(
        environment: AppEnvironment,
        healthEnabled: Bool,
        skipWeightEnabled: Bool = false,
        loginEnabled: Bool = false,
        goalEnabled: Bool = false,
        homeEnabled: Bool = false
    ) -> Bool {
        (healthEnabled || skipWeightEnabled || loginEnabled || goalEnabled || homeEnabled) && environment != .prod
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
            if let login {
                ForEach(Self.loginRows, id: \.titleKey) { item in
                    row(LocalizedStringKey(item.titleKey), login[keyPath: item.counter])
                }
            }
            if let goal {
                ForEach(Self.goalRows, id: \.titleKey) { item in
                    row(LocalizedStringKey(item.titleKey), goal.count(item.event))
                }
            }
            if let home {
                ForEach(Self.homeRows, id: \.titleKey) { item in
                    row(LocalizedStringKey(item.titleKey), home.count(item.event))
                }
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
