import Core
import DesignSystem
import SwiftUI

/// What the account section shows. Plain values, tested without UI.
struct AccountSectionModel: Equatable {
    enum Content: Equatable {
        /// The Apple button. Also while the Keychain was not read yet: signing in is already accepted.
        case signIn(isWorking: Bool, failure: LoginFailure?)
        /// `nil` name: "Conta Apple" (RN5).
        case signedIn(name: String?)
    }

    let content: Content

    init(state: AccountState) {
        content = switch state {
        case .loading, .signedOut: .signIn(isWorking: false, failure: nil)
        case .signingIn: .signIn(isWorking: true, failure: nil)
        case let .failed(failure): .signIn(isWorking: false, failure: failure)
        case let .signedIn(account): .signedIn(name: account.name?.value)
        }
    }

    var footerKey: String {
        switch content {
        case .signIn: "account.footer.signedOut"
        case .signedIn(name: .some): "account.footer.signedIn"
        case .signedIn(name: .none): "account.footer.noName"
        }
    }

    /// "Iniciando sessão…" or the failure, under the Apple button.
    var hasStatusRows: Bool {
        guard case let .signIn(isWorking, failure) = content else { return false }
        return isWorking || failure != nil
    }

    /// Signing out keeps the answers, and says so when there are any.
    static func signOutMessageKey(mentionsAnswers: Bool) -> String {
        mentionsAnswers ? "account.signOut.message.goal" : "account.signOut.message"
    }

    /// Inside the ring; `nil` shows a person instead.
    var initial: String? {
        guard case let .signedIn(name) = content else { return nil }
        return name?.first.map { String($0).uppercased() }
    }
}

extension LoginFailure {
    var iconName: String {
        switch self {
        case .offline: "wifi.exclamationmark"
        case .apple, .notSaved: "exclamationmark.triangle"
        }
    }

    var messageKey: String {
        switch self {
        case .offline: "login.error.offline"
        case .apple: "login.error.failed"
        case .notSaved: "login.error.notSaved"
        }
    }
}

/// "Conta" in Settings: sign in with Apple, or who is signed in and what can be done.
struct AccountSection: View {
    let session: AccountSession
    let deletion: AccountDeletion
    /// Owns the meals, for "Apagar conta e refeições".
    var today: TodayViewModel?
    /// The answers, which leave with the account.
    var support: AccountDeletionSupport?
    /// Settings closes, and the entry takes its place (RN10).
    var onSignedOut: () -> Void = {}

    var body: some View {
        AccountSectionContent(
            model: AccountSectionModel(state: session.state),
            onSignIn: { Task { await session.signIn() } },
            onRename: session.rename,
            onSignOut: signOut,
            deletion: deletion,
            deletionActions: AccountDeletionActions(session: session, today: today, support: support)
        )
    }

    private func signOut() async -> Bool {
        guard await session.signOut() else { return false }
        onSignedOut()
        return true
    }
}

/// The section itself, from a model.
struct AccountSectionContent: View {
    let model: AccountSectionModel
    let onSignIn: () -> Void
    /// `false`: the old name stays.
    let onRename: (String) async -> Bool
    /// `false`: nothing changed, and the person can try again.
    let onSignOut: () async -> Bool
    let deletion: AccountDeletion
    let deletionActions: AccountDeletionActions

    private enum FocusTarget: Hashable {
        case person
        case failure
    }

    /// The ring closes only when the person signs in here, not each time Settings opens.
    @State private var askedHere = false
    @State private var confirmsSignOut = false
    /// Read when the person asks, so the text does not change under the finger.
    @State private var signOutMentionsAnswers = false
    @State private var signOutFailed = false
    @State private var signInCount = 0
    @AccessibilityFocusState private var focus: FocusTarget?

    var body: some View {
        Section {
            switch model.content {
            case let .signIn(isWorking, _):
                appleButton(isWorking: isWorking)
            case let .signedIn(name):
                personRow(name)
                AccountNameButton(name: name, onRename: onRename)
                signOutButton
                AccountDeleteButton(deletion: deletion, actions: deletionActions)
            }
        } header: {
            Text("account.title")
        } footer: {
            if !model.hasStatusRows { footer }
        }
        .listSectionSpacing(model.hasStatusRows ? .compact : .default)
        .sensoryFeedback(.success, trigger: signInCount)
        .onChange(of: model.content) { _, content in contentChanged(content) }
        // Its own card: glued to the white capsule, the rows would lose their top corners.
        if model.hasStatusRows, case let .signIn(isWorking, failure) = model.content {
            Section {
                statusRows(isWorking: isWorking, failure: failure)
            } footer: {
                footer
            }
        }
    }

    private var footer: some View {
        Text(LocalizedStringKey(model.footerKey))
    }

    // MARK: Without a session

    private func appleButton(isWorking: Bool) -> some View {
        AppleSignInButton(height: 50, action: askApple)
            .disabled(isWorking)
            .frame(maxWidth: .infinity)
            .listRowInsets(EdgeInsets())
            .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private func statusRows(isWorking: Bool, failure: LoginFailure?) -> some View {
        if isWorking {
            HStack(spacing: 12) {
                ProgressView()
                Text("login.signingIn")
            }
            .accessibilityElement(children: .combine)
        }
        if let failure {
            Label {
                Text(LocalizedStringKey(failure.messageKey))
            } icon: {
                Image(systemName: failure.iconName).foregroundStyle(PratoColor.warning)
            }
            .accessibilityFocused($focus, equals: .failure)
            Button(action: askApple) {
                Text("action.tryAgain").foregroundStyle(PratoColor.accent)
            }
        }
    }

    private func askApple() {
        askedHere = true
        onSignIn()
    }

    // MARK: With a session

    private func personRow(_ name: String?) -> some View {
        HStack(spacing: 12) {
            AccountRing(initial: model.initial, closesOnAppear: askedHere)
            VStack(alignment: .leading, spacing: 2) {
                Group {
                    if let name {
                        Text(verbatim: name)
                    } else {
                        Text("account.noName")
                    }
                }
                .font(.headline)
                Text("account.method")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityFocused($focus, equals: .person)
    }

    private var signOutButton: some View {
        Button {
            signOutMentionsAnswers = deletionActions.answersAreThere
            confirmsSignOut = true
        } label: {
            Text("account.signOut").foregroundStyle(PratoColor.accent)
        }
        .confirmationDialog(
            Text("account.signOut.title"),
            isPresented: $confirmsSignOut,
            titleVisibility: .visible
        ) {
            Button("account.signOut", role: .destructive, action: signOut)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text(LocalizedStringKey(AccountSectionModel.signOutMessageKey(mentionsAnswers: signOutMentionsAnswers)))
        }
        .alert(Text("account.signOut.failed.title"), isPresented: $signOutFailed) {
            Button("action.tryAgain", action: signOut)
            Button("action.cancel", role: .cancel) {}
        } message: {
            Text("account.signOut.failed.body")
        }
    }

    private func signOut() {
        Task { signOutFailed = await !onSignOut() }
    }

    /// Haptic and VoiceOver focus only for what was asked here.
    private func contentChanged(_ content: AccountSectionModel.Content) {
        guard askedHere else { return }
        switch content {
        case .signedIn:
            signInCount += 1
            focus = .person
        case .signIn(_, .some):
            focus = .failure
        case .signIn(_, .none):
            break
        }
    }
}

/// The ring of the app icon, closed around the person: the initial, or a person without a name.
struct AccountRing: View {
    let initial: String?
    /// Starts open as in the icon and closes; otherwise already closed.
    let closesOnAppear: Bool

    @State private var progress: Double
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(initial: String?, closesOnAppear: Bool) {
        self.initial = initial
        self.closesOnAppear = closesOnAppear
        let start = closesOnAppear ? PlateMarkGeometry.openProgress : PlateMarkGeometry.closedProgress
        _progress = State(initialValue: start)
    }

    var body: some View {
        PlateMark(diameter: 44, progress: progress, glows: false) {
            Group {
                if let initial {
                    Text(verbatim: initial)
                } else {
                    Image(systemName: "person.fill")
                }
            }
            // Fixed size, like the ring: it is a drawing, and the name is written next to it.
            .font(.system(size: 18, weight: .semibold, design: .rounded))
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: 0.45)) {
                progress = PlateMarkGeometry.closedProgress
            }
        }
    }
}

#if DEBUG
@MainActor
private func previewForm(_ state: AccountState) -> some View {
    NavigationStack {
        Form {
            AccountSectionContent(
                model: AccountSectionModel(state: state),
                onSignIn: {},
                onRename: { _ in true },
                onSignOut: { true },
                deletion: AccountDeletion(),
                deletionActions: AccountDeletionActions(onlyAccount: { true })
            )
        }
        .navigationTitle(Text("settings.title"))
        .navigationBarTitleDisplayMode(.inline)
    }
    .preferredColorScheme(.dark)
}

#Preview("Conta: Sem sessão") { previewForm(.signedOut) }

#Preview("Conta: Carregando") { previewForm(.signingIn) }

#Preview("Conta: Sem internet") { previewForm(.failed(.offline)) }

#Preview("Conta: Ana") { previewForm(.signedIn(Account(name: DisplayName("Ana")))) }

#Preview("Conta: Sem nome") { previewForm(.signedIn(Account(name: nil))) }

#Preview("Conta: Falha, XXXL") { previewForm(.failed(.apple)).dynamicTypeSize(.accessibility3) }
#endif
