import Core
import DesignSystem
import SwiftUI

/// When the "Sua sessão foi encerrada." card shows (RN13). Plain values, tested without UI.
struct AccountEndedBannerModel: Equatable {
    static let autoDismissDelay: Duration = .seconds(6)

    /// The session ended and nobody closed the card yet.
    var hasEnded: Bool
    /// The Apple Health card is in the same place and goes first.
    var healthNoticeShowing = false
    /// Never on top of a result that is being spoken.
    var isSpeaking = false
    var isSettingsOpen = false
    /// Settings covers the screen below, so it shows the card itself.
    var hostedBySettings = false

    var isVisible: Bool {
        hasEnded && !healthNoticeShowing && !isSpeaking && isSettingsOpen == hostedBySettings
    }

    /// With VoiceOver the card stays until "OK".
    static func autoDismisses(voiceOver: Bool) -> Bool {
        !voiceOver
    }
}

/// Why the session ended, without interrupting. Closes by itself, with "OK" or swiping up.
struct AccountEndedBanner: View {
    let onDismiss: () -> Void

    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize {
                Image(systemName: "person.crop.circle.badge.xmark")
                    .font(.title2)
                    .foregroundStyle(PratoColor.textSecondary)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 2) {
                Text("account.revoked.title")
                    .font(.subheadline.weight(.semibold))
                Text("account.revoked.body")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(action: onDismiss) {
                Text("action.ok")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        // In Settings it lands on the white Apple button, which would wash out the text through the glass.
        .background(PratoColor.surfaceRaised.opacity(0.85), in: RoundedRectangle(cornerRadius: 20))
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .foregroundStyle(PratoColor.textPrimary)
        .gesture(DragGesture(minimumDistance: 12).onEnded { value in
            if value.translation.height < 0 { onDismiss() }
        })
        .accessibilityAction(.escape, onDismiss)
        .task { await announceThenDismiss() }
    }

    private func announceThenDismiss() async {
        guard AccountEndedBannerModel.autoDismisses(voiceOver: voiceOver) else {
            let text = String(localized: "account.revoked.title") + " " + String(localized: "account.revoked.body")
            AccessibilityNotification.Announcement(text).post()
            return
        }
        do {
            try await Task.sleep(for: AccountEndedBannerModel.autoDismissDelay)
            onDismiss()
        } catch {
            // Cancelled: the card left the screen before the timer.
        }
    }
}

/// Puts the card at the top of whatever is showing, in the place of the Apple Health one.
struct AccountEndedOverlay: ViewModifier {
    let session: AccountSession?
    let health: HealthSyncCoordinator?
    let isSpeaking: Bool
    let hostedBySettings: Bool
    /// The end of the top of the home.
    let header: CGFloat?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var pillLineHeight = NoticePlacement.pillLineHeight

    private var isVisible: Bool {
        AccountEndedBannerModel(
            hasEnded: session?.showsEndedNotice == true,
            healthNoticeShowing: health?.backfillNotice != nil,
            isSpeaking: isSpeaking,
            isSettingsOpen: session?.isSettingsOpen == true,
            hostedBySettings: hostedBySettings
        ).isVisible
    }

    private var topPadding: CGFloat {
        hostedBySettings ? 8 : NoticePlacement.top(pillLineHeight: pillLineHeight, below: header)
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if isVisible, let session {
                    AccountEndedBanner(onDismiss: session.dismissEndedNotice)
                        .padding(.horizontal, 20)
                        .padding(.top, topPadding)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: isVisible)
    }
}

extension View {
    /// The RN13 card on top of this view (nothing with the `login` flag off).
    func accountEndedNotice(
        _ session: AccountSession?,
        after health: HealthSyncCoordinator?,
        isSpeaking: Bool = false,
        hostedBySettings: Bool = false,
        below header: CGFloat? = nil
    ) -> some View {
        modifier(AccountEndedOverlay(
            session: session,
            health: health,
            isSpeaking: isSpeaking,
            hostedBySettings: hostedBySettings,
            header: header
        ))
    }
}

#if DEBUG
#Preview("Sessão encerrada") {
    AccountEndedBanner {}
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("Sessão encerrada, XXXL") {
    AccountEndedBanner {}
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
#endif
