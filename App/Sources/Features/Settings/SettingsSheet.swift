import DesignSystem
import SwiftUI

/// What Settings shows besides Apple Health. Built once by `AppComposition` (flags read there, S8).
struct SettingsInfo {
    var catalogVersion: String
    /// The `skipWeight` flag: "Sobre os valores" explains the range and Diagnostics counts meals.
    var skipWeightEnabled = false
    /// The `photoAnalysis` flag: the permission to send photos, and the sources of the new table.
    var sendsPhotos = false
    /// Meals by confidence for Diagnostics; `nil` when unavailable.
    var mealCounts: @MainActor () -> MealCounts? = { nil }
    /// Times "Add weight" was used (3b, Diagnostics).
    var addWeightUsed: @MainActor () -> Int = { 0 }
    /// `nil` with the `login` flag off: no account section (RN16).
    var account: AccountSession?
    /// `nil` with the `dailyGoal` flag off. The answers stay in the book: never a copy here (RN35).
    var goal: GoalBook?
    /// How many times the questionnaire was seen, completed and skipped; `nil` with the `dailyGoal` flag off.
    var goalCounters: GoalCounters?
    /// How many times the home and its camera were opened; `nil` with the `home` flag off.
    var homeCounters: HomeCounters?
    /// What leaves with the account besides the name and the meals.
    var deletionSupport: AccountDeletionSupport?
}

/// Settings: the account (`login` flag on), "Minha estimativa" (`dailyGoal` flag on), "Speak result", the Apple Health status (flag on, slice 2b), where the numbers come from
/// and, in Dev/QA with Apple Health, Skip weight, the login or the daily goal on, the Diagnostics counters (RN19).
struct SettingsSheet: View {
    let info: SettingsInfo
    /// The day list below, which owns the meals and Apple Health.
    var today: TodayViewModel?
    var environment: AppEnvironment = .current

    @AppStorage(SpeechSettings.speakResultEntry) private var speakResult = SpeechSettings.speakResultDefault
    @State private var accountDeletion = AccountDeletion()
    @State private var estimate = EstimateSettings()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                if let account = info.account {
                    AccountSection(
                        session: account, deletion: accountDeletion, today: today, support: info.deletionSupport,
                        onSignedOut: leaveToEntry
                    )
                }
                if let goal = info.goal {
                    EstimateSection(book: goal, estimate: estimate)
                }
                Section {
                    Toggle("settings.speak", isOn: $speakResult)
                        .tint(PratoColor.accent)
                } footer: {
                    Text("settings.speak.footer")
                }
                if info.sendsPhotos {
                    PhotoSendSection()
                }
                if let health, HealthStatusSection.isVisible(health: health) {
                    HealthStatusSection(health: health)
                }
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
            // The 2c notice shows here while Settings covers the root screen.
            .healthBackfillNotice(health, hostedBySettings: true)
            .accountEndedNotice(info.account, after: health, hostedBySettings: true)
            .estimateScreens(estimate, name: personName)
            .navigationTitle(Text("settings.title"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("action.ok") { dismiss() }
                }
            }
        }
        .sheet(isPresented: $accountDeletion.showsNextStep, onDismiss: leaveToEntry) { deletedSheet }
        .presentationDragIndicator(.visible)
        .onAppear { settingsOpened(true) }
        .onDisappear { settingsOpened(false) }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var deletedSheet: some View {
        if let account = info.account {
            AccountDeletedSheet(model: accountDeletion.summary) {
                accountDeletion.tryAnswersAgain(
                    AccountDeletionActions(session: account, today: today, support: info.deletionSupport)
                )
            }
        }
    }

    /// There is no account anymore: the entry comes in below while Settings closes.
    private func leaveToEntry() {
        settingsOpened(false)
        dismiss()
    }

    /// Notices show here while Settings covers the screen below.
    private func settingsOpened(_ isOpen: Bool) {
        health?.isSettingsOpen = isOpen
        info.account?.isSettingsOpen = isOpen
        // The file may open now, or the goal may have changed with the age.
        if isOpen { info.goal?.refresh() }
    }

    private var personName: String? {
        guard case let .signedIn(account) = info.account?.state else { return nil }
        return account.name?.value
    }

    private var health: HealthSyncCoordinator? { today?.health }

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

#if DEBUG
#Preview("Settings") {
    Color.black.sheet(isPresented: .constant(true)) {
        SettingsSheet(info: SettingsInfo(catalogVersion: "TACO-4-2011+prato-1"))
    }
}

#Preview("Settings · Skip weight on") {
    Color.black.sheet(isPresented: .constant(true)) {
        SettingsSheet(info: SettingsInfo(
            catalogVersion: "TACO-4-2011+prato-1",
            skipWeightEnabled: true,
            mealCounts: { MealCounts(weighed: 12, photo: 5) },
            addWeightUsed: { 2 }
        ))
    }
}
#endif
