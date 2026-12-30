import Core
import DesignSystem
import SwiftUI
import UIKit

/// The entry (RN2, RN3), before the rest of the app and again after signing out: sign in with Apple or
/// continue without an account.
struct LoginScreen: View {
    let session: AccountSession
    /// The ring is already on its way to the next screen, drawn above this screen.
    var hidesRing = false
    /// Time to go on, with the place of the ring. Called once.
    let onFinish: (CGRect?) -> Void

    /// With a session that was already there, nobody asked for a welcome.
    @State private var askedHere = false
    @State private var hasFinished = false
    @State private var closedRingCount = 0
    @State private var ringFrame: CGRect?
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private var model: LoginScreenModel { LoginScreenModel(state: session.state) }

    var body: some View {
        LoginContent(
            model: model,
            hidesRing: hidesRing,
            onRingFrame: { ringFrame = $0 },
            onSignIn: signIn,
            onContinue: continueWithoutAccount
        )
            .overlay {
                // A tap anywhere skips the welcome.
                if model.isWelcome {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: finish)
                        .accessibilityHidden(true)
                }
            }
            .sensoryFeedback(.success, trigger: closedRingCount)
            .onAppear(perform: session.entryShown)
            .onChange(of: model.phase) { announce() }
            .task(id: model.isWelcome) { await welcomeThenFinish() }
            .onReceive(NotificationCenter.default.publisher(
                for: UIAccessibility.announcementDidFinishNotification
            )) { notification in
                // Also sent for "Iniciando sessão…", which must not cut the welcome.
                let said = notification.userInfo?[UIAccessibility.announcementStringValueUserInfoKey] as? String
                if model.isWelcome, said == model.announcement { finish() }
            }
            .preferredColorScheme(.dark)
    }

    private func signIn() {
        askedHere = true
        Task { await session.signIn() }
    }

    private func continueWithoutAccount() {
        session.continueWithoutAccount()
        finish()
    }

    private func announce() {
        guard let text = model.announcement, askedHere else { return }
        AccessibilityNotification.Announcement(text).post()
    }

    private func welcomeThenFinish() async {
        guard model.isWelcome else { return }
        guard askedHere else {
            finish()
            return
        }
        do {
            try await Task.sleep(for: LoginTiming.closing)
            closedRingCount += 1
            try await Task.sleep(for: LoginTiming.greeting(voiceOver: voiceOver))
            finish()
        } catch {
            // Cancelled: the screen left before the timer.
        }
    }

    private func finish() {
        guard !hasFinished else { return }
        hasFinished = true
        onFinish(ringFrame)
    }
}
