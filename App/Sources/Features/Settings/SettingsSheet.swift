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

    /// The `home` flag: the person in the home opens "Minha conta".
    var hasHome: Bool { homeCounters != nil }
}

/// "Minha conta", opened by the person in the home: who is signed in, the estimate, the answers, signing out and
/// deleting. "Ajustes" and "Sobre" are one tap away.
/// With the `home` flag off it is the old Settings, with everything in one list.
struct SettingsSheet: View {
    enum Page: Hashable {
        case preferences
        case about
    }

    let info: SettingsInfo
    /// The day list below, which owns the meals and Apple Health.
    var today: TodayViewModel?
    var environment: AppEnvironment = .current

    @State private var path: [Page] = []
    @State private var accountDeletion = AccountDeletion()
    @State private var estimate = EstimateSettings()
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack(path: $path) {
            page(isOnTop: path.isEmpty) {
                if info.hasHome { accountSections } else { settingsSections }
            }
            .estimateScreens(estimate, name: personName)
            .navigationTitle(Text(info.hasHome ? "account.screen.title" : "settings.title"))
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("action.ok") { dismiss() }
                }
            }
            .navigationDestination(for: Page.self) { page in
                switch page {
                case .preferences:
                    self.page(isOnTop: true) { preferences }.navigationTitle(Text("settings.title"))
                case .about:
                    self.page(isOnTop: true) { AboutSections(info: info) }.navigationTitle(Text("about.title"))
                }
            }
        }
        .sheet(isPresented: $accountDeletion.showsNextStep, onDismiss: leaveToEntry) { deletedSheet }
        .presentationDragIndicator(.visible)
        .onAppear { settingsOpened(true) }
        .onDisappear { settingsOpened(false) }
        .preferredColorScheme(.dark)
    }

    /// The notices show here while this covers the root screen, and only on the page that is on top.
    private func page(isOnTop: Bool, @ViewBuilder content: () -> some View) -> some View {
        Form(content: content)
            .healthBackfillNotice(isOnTop ? health : nil, hostedBySettings: true)
            .accountEndedNotice(isOnTop ? info.account : nil, after: health, hostedBySettings: true)
            .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Sections

    @ViewBuilder
    private var accountSections: some View {
        accountSection(showsExit: false)
        if let goal = info.goal {
            EstimateSection(book: goal, estimate: estimate, showsAnswers: true)
        }
        Section {
            NavigationLink(value: Page.preferences) { Text("settings.title") }
            NavigationLink(value: Page.about) {
                LabeledContent("about.title") { Text("about.version \(AppVersion().number)") }
            }
        }
        if let account = info.account, account.state.isSignedIn {
            Section {
                AccountExitButtons(
                    deletion: accountDeletion,
                    deletionActions: deletionActions(account),
                    onSignOut: { await account.signOut(then: leaveToEntry) }
                )
            }
        }
    }

    @ViewBuilder
    private var settingsSections: some View {
        accountSection(showsExit: true)
        if let goal = info.goal {
            EstimateSection(book: goal, estimate: estimate)
        }
        preferences
    }

    private var preferences: some View {
        PreferencesSections(info: info, health: health, environment: environment)
    }

    @ViewBuilder
    private func accountSection(showsExit: Bool) -> some View {
        if let account = info.account {
            AccountSection(
                session: account, deletion: accountDeletion, today: today, support: info.deletionSupport,
                showsExit: showsExit, onSignedOut: leaveToEntry
            )
        }
    }

    private func deletionActions(_ account: AccountSession) -> AccountDeletionActions {
        AccountDeletionActions(session: account, today: today, support: info.deletionSupport)
    }

    @ViewBuilder
    private var deletedSheet: some View {
        if let account = info.account {
            AccountDeletedSheet(model: accountDeletion.summary) {
                accountDeletion.tryAnswersAgain(deletionActions(account))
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
