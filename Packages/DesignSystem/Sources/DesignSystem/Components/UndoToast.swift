#if canImport(SwiftUI)
import SwiftUI

/// A text button on the right of the toast ("Desfazer", "Ajustes"). The title comes from the app's String Catalog.
public struct ToastAction {
    let titleKey: LocalizedStringKey
    let handler: () -> Void

    public init(_ titleKey: LocalizedStringKey, handler: @escaping () -> Void) {
        self.titleKey = titleKey
        self.handler = handler
    }
}

/// Glass toast: a leading ring or symbol, one or two lines of text and up to two text actions.
/// The ring becomes the heart in the same place (`matchedGeometryEffect`) when the phase changes.
/// In accessibility text sizes it becomes a column so the text never truncates.
/// The toast only draws; whoever shows it decides the phase and when to hide it.
public struct UndoToast: View {
    private let message: Text
    private let detail: Text?
    private let leading: ToastLeading
    private let actions: [ToastAction]

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    public init(message: Text, detail: Text? = nil, leading: ToastLeading, actions: [ToastAction] = []) {
        self.message = message
        self.detail = detail
        self.leading = leading
        self.actions = actions
    }

    /// Slice 1a toast: countdown ring and "Desfazer".
    public init(
        message: Text,
        detail: Text? = nil,
        undoTitleKey: LocalizedStringKey,
        countdown: UndoCountdown,
        onUndo: @escaping () -> Void
    ) {
        self.init(
            message: message,
            detail: detail,
            leading: .countdown(countdown),
            actions: [ToastAction(undoTitleKey, handler: onUndo)]
        )
    }

    public var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            HStack(spacing: 12) {
                ToastLeadingView(leading: leading)
                texts
            }
            if !actions.isEmpty {
                HStack(spacing: 4) {
                    ForEach(actions.indices, id: \.self) { index in
                        actionButton(actions[index])
                    }
                }
                .frame(maxWidth: typeSize.isAccessibilitySize ? .infinity : nil, alignment: .trailing)
            }
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35), value: leading)
        .accessibilityElement(children: .contain)
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 2) {
            message
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PratoColor.textPrimary)
                .contentTransition(.opacity)
            if let detail {
                detail
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private func actionButton(_ action: ToastAction) -> some View {
        Button(action: action.handler) {
            Text(action.titleKey, bundle: .main)
                .font(.headline)
                .foregroundStyle(PratoColor.accent)
                .frame(minWidth: 44, minHeight: 44)
                .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
    }
}

/// Ring (still or counting) or symbol, 28 pt scaled with Dynamic Type. Hidden from VoiceOver.
private struct ToastLeadingView: View {
    let leading: ToastLeading

    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var diameter = 28.0

    var body: some View {
        Group {
            switch leading {
            case .waiting:
                ring(at: .now)
            case .countdown:
                TimelineView(.animation(minimumInterval: reduceMotion ? 1 : nil)) { context in
                    ring(at: context.date)
                }
            case let .symbol(name, tint, effect):
                ToastSymbol(name: name, color: Color(hex: tint.hex), effect: effect.applied(reduceMotion: reduceMotion))
                    .matchedGeometryEffect(id: "toast-leading", in: namespace)
            }
        }
        .frame(width: diameter, height: diameter)
        .accessibilityHidden(true)
    }

    private func ring(at date: Date) -> some View {
        ZStack {
            Circle()
                .stroke(PratoColor.textSecondary.opacity(0.3), lineWidth: 3)
            Circle()
                .trim(from: 0, to: leading.ringProgress(at: date) ?? 0)
                .stroke(PratoColor.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(verbatim: "\(leading.secondsShown(at: date) ?? 0)")
                .font(.caption2.weight(.semibold).monospacedDigit())
                .foregroundStyle(PratoColor.textPrimary)
        }
        .matchedGeometryEffect(id: "toast-leading", in: namespace)
    }
}

/// The heart and its motion: pulse while writing, one bounce when it arrives.
private struct ToastSymbol: View {
    let name: String
    let color: Color
    let effect: ToastSymbolEffect

    @State private var bounces = 0

    var body: some View {
        Image(systemName: name)
            .resizable()
            .scaledToFit()
            .foregroundStyle(color)
            .symbolEffect(.pulse, isActive: effect == .pulse)
            .symbolEffect(.bounce, value: bounces)
            .onAppear {
                if effect == .bounce { bounces += 1 }
            }
    }
}

#Preview("Save toast phases") {
    ToastPhasesPreview()
}

#Preview("Save toast phases · accessibility XXXL") {
    ToastPhasesPreview()
        .dynamicTypeSize(.accessibility3)
}

private struct ToastPhasesPreview: View {
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                UndoToast(
                    message: Text(verbatim: "Refeição salva."),
                    detail: Text(verbatim: "Pedindo acesso ao Apple Saúde…"),
                    leading: .waiting(),
                    actions: [ToastAction("Desfazer") {}]
                )
                UndoToast(
                    message: Text(verbatim: "Refeição salva no Prato."),
                    detail: Text(verbatim: "O Apple Saúde está desligado para o Prato."),
                    leading: .countdown(UndoCountdown(startedAt: .now)),
                    actions: [ToastAction("Ajustes") {}, ToastAction("Desfazer") {}]
                )
                UndoToast(
                    message: Text(verbatim: "Refeição salva."),
                    leading: .symbol(name: "heart", tint: .textSecondary, effect: .pulse)
                )
                UndoToast(
                    message: Text(verbatim: "No Apple Saúde"),
                    leading: .symbol(name: "heart.fill", tint: .healthHeart, effect: .bounce)
                )
                UndoToast(
                    message: Text(verbatim: "Refeição salva no Prato."),
                    detail: Text(verbatim: "Não consegui gravar no Apple Saúde agora; tento de novo depois."),
                    leading: .symbol(name: "arrow.clockwise.heart", tint: .warning, effect: .none)
                )
            }
            .padding()
        }
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
    }
}
#endif
