import Core
import DesignSystem
import SwiftUI

/// The layout of the entry, from a model: ring, texts and the two buttons fixed at the bottom.
struct LoginContent: View {
    let model: LoginScreenModel
    var hidesRing = false
    var onRingFrame: (CGRect) -> Void = { _ in }
    let onSignIn: () -> Void
    let onContinue: () -> Void

    private static let noticeID = "notice"

    @ScaledMetric(relativeTo: .headline) private var buttonHeight: CGFloat = 56
    @Environment(\.dynamicTypeSize) private var typeSize
    /// The ring draws itself and the texts come with it. The buttons do not wait.
    @State private var hasArrived = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @AccessibilityFocusState private var isNoticeFocused: Bool

    private var isLargeText: Bool { typeSize.isAccessibilitySize }

    var body: some View {
        GeometryReader { proxy in
            ScrollViewReader { scroller in
                ScrollView {
                    let spacing = isLargeText ? 20 : LoginLayout.spacing(availableHeight: proxy.size.height)
                    VStack(spacing: spacing) {
                        LoginHeader(
                            phase: model.phase,
                            diameter: LoginLayout.ringDiameter(availableHeight: proxy.size.height),
                            hasArrived: hasArrived,
                            hidesRing: hidesRing,
                            onRingFrame: onRingFrame
                        )
                        texts(spacing: spacing)
                            .opacity(model.isWelcome || !hasArrived ? 0 : 1)
                            .accessibilityHidden(model.isWelcome)
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
                }
                .scrollBounceBehavior(.basedOnSize)
                .onChange(of: model.failure) { _, failure in
                    guard failure != nil else { return }
                    if isLargeText { withAnimation { scroller.scrollTo(Self.noticeID, anchor: .top) } }
                    isNoticeFocused = true
                }
            }
        }
        .safeAreaInset(edge: .bottom, spacing: 0) { buttons }
        .background { LoginBackground() }
        .animation(.easeInOut(duration: LoginTiming.fade.seconds), value: model.phase)
        .onAppear {
            withAnimation(reduceMotion ? nil : .easeOut(duration: LoginTiming.arrival.seconds)) { hasArrived = true }
        }
    }

    private func texts(spacing: CGFloat) -> some View {
        VStack(alignment: isLargeText ? .leading : .center, spacing: spacing) {
            Text("login.headline")
                .font(.title2.weight(.semibold))
                .foregroundStyle(PratoColor.textPrimary)
            if let failure = model.failure {
                LoginErrorNotice(failure: failure, onRetry: onSignIn)
                    .accessibilityFocused($isNoticeFocused)
                    .id(Self.noticeID)
            } else {
                Text("login.benefit")
                    .font(.body)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Image(systemName: "iphone").accessibilityHidden(true)
                Text("login.mealsStay")
            }
            .font(.footnote)
            .foregroundStyle(PratoColor.textSecondary)
        }
        .multilineTextAlignment(isLargeText ? .leading : .center)
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: isLargeText ? .leading : .center)
    }

    private var buttons: some View {
        VStack(spacing: 8) {
            AppleSignInButton(height: LoginLayout.appleButtonHeight(scaled: buttonHeight), action: onSignIn)
                .disabled(!model.acceptsSignIn)
            Button(action: onContinue) {
                Text("login.continueWithout")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 24)
        .padding(.vertical, 8)
        // The texts scroll under the buttons.
        .background(isLargeText ? PratoColor.background : .clear)
        .opacity(model.isWelcome ? 0 : 1)
        .disabled(model.isWelcome)
        .accessibilityHidden(model.isWelcome)
    }
}

/// Gradient of the app icon, with a very light glow behind the ring.
private struct LoginBackground: View {
    var body: some View {
        ZStack {
            LinearGradient(
                colors: [PratoColor.surfaceRaised, PratoColor.background],
                startPoint: .top,
                endPoint: .bottom
            )
            RadialGradient(
                colors: [PratoColor.accent.opacity(0.10), .clear],
                center: UnitPoint(x: 0.5, y: 0.3),
                startRadius: 20,
                endRadius: 320
            )
        }
        .ignoresSafeArea()
    }
}

#if DEBUG
@MainActor
private func previewEntry(_ state: AccountState) -> some View {
    LoginContent(model: LoginScreenModel(state: state), onSignIn: {}, onContinue: {})
        .preferredColorScheme(.dark)
}

#Preview("Entrada") { previewEntry(.signedOut) }

#Preview("Entrada: Carregando") { previewEntry(.signingIn) }

#Preview("Entrada: Sem internet") { previewEntry(.failed(.offline)) }

#Preview("Entrada: Olá, Ana") { previewEntry(.signedIn(Account(name: DisplayName("Ana")))) }

#Preview("Entrada: Nome longo") {
    previewEntry(.signedIn(Account(name: DisplayName("Maximiliano Wolfeschlegel"))))
}

#Preview("Entrada: Sem nome") { previewEntry(.signedIn(Account(name: nil))) }

#Preview("Entrada: iPhone SE") { previewEntry(.failed(.apple)).frame(width: 375, height: 647) }

#Preview("Entrada: XXXL") { previewEntry(.failed(.apple)).dynamicTypeSize(.accessibility3) }
#endif
