import Core
import DesignSystem
import SwiftUI
import UIKit

/// The entry (RN2, RN3), shown once before the camera: sign in with Apple or continue without an account.
struct LoginScreen: View {
    let session: AccountSession
    /// Time to go to the camera. Called once.
    let onFinish: () -> Void

    /// With a session that was already there, nobody asked for a welcome.
    @State private var askedHere = false
    @State private var hasFinished = false
    @State private var welcomeCount = 0
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private var model: LoginScreenModel { LoginScreenModel(state: session.state) }

    var body: some View {
        LoginContent(model: model, onSignIn: signIn, onContinue: continueWithoutAccount)
            .overlay {
                // A tap anywhere skips the welcome.
                if model.isWelcome {
                    Color.clear
                        .contentShape(Rectangle())
                        .onTapGesture(perform: finish)
                        .accessibilityHidden(true)
                }
            }
            .sensoryFeedback(.success, trigger: welcomeCount)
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
        welcomeCount += 1
        do {
            try await Task.sleep(for: LoginTiming.welcome(voiceOver: voiceOver))
            finish()
        } catch {
            // Cancelled: the screen left before the timer.
        }
    }

    private func finish() {
        guard !hasFinished else { return }
        hasFinished = true
        onFinish()
    }
}

/// How long each part of the entry takes.
enum LoginTiming {
    /// The ring closes, and "Olá, Ana" stays for 0.9 s. With VoiceOver the camera waits for the end of the
    /// announcement; this is only the limit.
    static func welcome(voiceOver: Bool) -> Duration {
        voiceOver ? .seconds(5) : .milliseconds(1_350)
    }

    /// Shorter waits show nothing, so a fast answer does not blink.
    static let loadingDelay: Duration = .milliseconds(300)
}
