import DesignSystem
import SwiftUI

/// The ring of the icon and "Prato". Signed in, the ring closes around the person: "Olá, Ana".
/// With accessibility text sizes the ring becomes a glyph next to the text.
struct LoginHeader: View {
    let phase: LoginScreenModel.Phase
    let diameter: CGFloat

    private static let glyphDiameter: CGFloat = 56

    @State private var showsProgress = false
    @Environment(\.dynamicTypeSize) private var typeSize

    private var isWelcome: Bool {
        if case .welcome = phase { true } else { false }
    }

    private var welcomeName: String? {
        if case let .welcome(name) = phase { name } else { nil }
    }

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                inline
            } else {
                stacked
            }
        }
        .task(id: phase) { await showProgressAfterDelay() }
    }

    private func showProgressAfterDelay() async {
        showsProgress = false
        guard phase == .signingIn else { return }
        try? await Task.sleep(for: LoginTiming.loadingDelay)
        guard !Task.isCancelled else { return }
        showsProgress = true
    }

    // MARK: Layouts

    private var stacked: some View {
        VStack(spacing: 28) {
            ring(diameter: diameter, glows: true) {
                welcomeInsideRing
            }
            if let name = nameUnderRing {
                Text(verbatim: name)
                    .font(.system(.largeTitle, design: .rounded, weight: .bold))
                    .foregroundStyle(PratoColor.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineLimit(2)
                    .minimumScaleFactor(0.6)
                    .accessibilityHidden(true)
            } else {
                wordmark
                    .opacity(isWelcome ? 0 : 1)
                    .accessibilityHidden(isWelcome)
            }
        }
    }

    private var inline: some View {
        HStack(spacing: 14) {
            ring(diameter: Self.glyphDiameter, glows: false) {
                Image(systemName: "checkmark").font(.system(size: 24, weight: .bold))
            }
            if let welcomeName {
                VStack(alignment: .leading, spacing: 0) {
                    Text("login.welcome").font(.title3).foregroundStyle(PratoColor.textSecondary)
                    Text(verbatim: welcomeName).font(.system(.largeTitle, design: .rounded, weight: .bold))
                }
                .accessibilityHidden(true)
            } else {
                wordmark
                    .opacity(isWelcome ? 0 : 1)
                    .accessibilityHidden(isWelcome)
            }
            Spacer(minLength: 0)
        }
        .foregroundStyle(PratoColor.textPrimary)
    }

    private var wordmark: some View {
        Text(verbatim: "Prato")
            .font(.system(.largeTitle, design: .rounded, weight: .bold))
            .foregroundStyle(PratoColor.textPrimary)
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            .accessibilityAddTraits(.isHeader)
    }

    // MARK: Ring

    private func ring(diameter: CGFloat, glows: Bool, @ViewBuilder welcome: () -> some View) -> some View {
        let welcome = welcome()
        return PlateMark(
            diameter: diameter,
            progress: isWelcome ? PlateMarkGeometry.closedProgress : PlateMarkGeometry.openProgress,
            glows: glows
        ) {
            if isWelcome {
                welcome
            } else if showsProgress {
                ProgressView()
                    .controlSize(glows ? .large : .regular)
                    .tint(PratoColor.textPrimary)
            } else {
                PlateCutlery(diameter: diameter)
            }
        }
    }

    private var nameSizeInsideRing: CGFloat? {
        welcomeName.flatMap { LoginLayout.nameSizeInsideRing($0, diameter: diameter) }
    }

    private var nameUnderRing: String? {
        nameSizeInsideRing == nil ? welcomeName : nil
    }

    @ViewBuilder
    private var welcomeInsideRing: some View {
        if let name = welcomeName {
            VStack(spacing: 0) {
                Text("login.welcome")
                    .font(nameSizeInsideRing == nil ? .title : .title3)
                    .foregroundStyle(PratoColor.textSecondary)
                if let size = nameSizeInsideRing {
                    Text(verbatim: name)
                        .font(.system(size: size, weight: .bold, design: .rounded))
                        .foregroundStyle(PratoColor.textPrimary)
                        .lineLimit(1)
                        .fixedSize()
                }
            }
        } else {
            Image(systemName: "checkmark")
                .font(.system(size: diameter * 0.3, weight: .bold, design: .rounded))
                .foregroundStyle(PratoColor.textPrimary)
        }
    }
}
