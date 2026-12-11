// Prototype only: the save toast with its Apple Health phases (02-design.md, "Fases do toast").
import DesignSystem
import SwiftUI

struct ProtoHealthSaveToast: View {
    let phase: ProtoToastPhase
    /// "O Apple Saúde está desligado para o Prato." (RN18, once per session).
    var showsHealthOff = false
    var onUndo: () -> Void = {}
    var onOpenSettings: () -> Void = {}

    @Namespace private var namespace
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @ScaledMetric(relativeTo: .subheadline) private var leadingSize = 28.0

    var body: some View {
        let layout = typeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
            : AnyLayout(HStackLayout(spacing: 12))
        layout {
            HStack(spacing: 12) {
                leading
                    .frame(width: leadingSize, height: leadingSize)
                    .accessibilityHidden(true)
                texts
            }
            trailing
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.35), value: phase)
    }

    // MARK: Leading: countdown ring that becomes the heart

    @ViewBuilder
    private var leading: some View {
        switch phase {
        case .waitingForPermission:
            ring(progress: 1, seconds: 5)
        case let .counting(countdown):
            TimelineView(.animation(minimumInterval: reduceMotion ? 1 : nil)) { context in
                ring(progress: countdown.progress(at: context.date), seconds: countdown.secondsLeft(at: context.date))
            }
        case .writing:
            heart("heart", color: PratoColor.textSecondary)
                .symbolEffect(.pulse, isActive: !reduceMotion)
        case .inHealth:
            heart("heart.fill", color: ProtoHealthColor.heart)
                .symbolEffect(.bounce, value: reduceMotion ? 0 : 1)
        case .writeFailed:
            heart("arrow.clockwise.heart", color: PratoColor.warning)
        case .deletedHealthKept:
            heart("heart.slash", color: PratoColor.textSecondary)
        }
    }

    private func ring(progress: Double, seconds: Int) -> some View {
        ZStack {
            Circle().stroke(PratoColor.textSecondary.opacity(0.3), lineWidth: 3)
            Circle()
                .trim(from: 0, to: progress)
                .stroke(PratoColor.accent, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
            Text(verbatim: "\(seconds)")
                .font(.caption2.weight(.semibold).monospacedDigit())
        }
        .matchedGeometryEffect(id: "toast-leading", in: namespace)
    }

    private func heart(_ name: String, color: Color) -> some View {
        Image(systemName: name)
            .resizable()
            .scaledToFit()
            .foregroundStyle(color)
            .matchedGeometryEffect(id: "toast-leading", in: namespace)
    }

    // MARK: Texts

    private var texts: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(verbatim: title)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PratoColor.textPrimary)
                .contentTransition(.opacity)
            if let detail {
                Text(verbatim: detail)
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        switch phase {
        case .waitingForPermission, .writing: "Refeição salva."
        case .counting: showsHealthOff ? "Refeição salva no Prato." : "Refeição salva."
        case .inHealth: "No Apple Saúde"
        case .writeFailed: "Refeição salva no Prato."
        case .deletedHealthKept: "Apagada no Prato."
        }
    }

    private var detail: String? {
        switch phase {
        case .waitingForPermission: "Pedindo acesso ao Apple Saúde…"
        case .counting: showsHealthOff ? "O Apple Saúde está desligado para o Prato." : nil
        case .writeFailed: "Não consegui gravar no Apple Saúde agora; tento de novo depois."
        case .deletedHealthKept: "No Apple Saúde ela continua; apague por lá."
        case .writing, .inHealth: nil
        }
    }

    // MARK: Trailing actions

    @ViewBuilder
    private var trailing: some View {
        switch phase {
        case .waitingForPermission, .counting:
            HStack(spacing: 4) {
                if showsHealthOff { textButton("Ajustes", action: onOpenSettings) }
                textButton("Desfazer", action: onUndo)
            }
        default:
            EmptyView()
        }
    }

    private func textButton(_ title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                .foregroundStyle(PratoColor.accent)
                .frame(minWidth: 44, minHeight: 44)
                .padding(.horizontal, 4)
        }
        .buttonStyle(.plain)
    }
}

// MARK: Previews

private struct ProtoToastGallery: View {
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                caption("1ª vez: esperando o sheet do sistema")
                ProtoHealthSaveToast(phase: .waitingForPermission)
                caption("Contando (Desfazer)")
                ProtoHealthSaveToast(phase: .counting(UndoCountdown(startedAt: .now)))
                caption("Negado, 1ª refeição da sessão (RN18)")
                ProtoHealthSaveToast(phase: .counting(UndoCountdown(startedAt: .now)), showsHealthOff: true)
                caption("Gravando")
                ProtoHealthSaveToast(phase: .writing)
                caption("No Apple Saúde (3 primeiras)")
                ProtoHealthSaveToast(phase: .inHealth)
                caption("Falhou (1ª da sessão)")
                ProtoHealthSaveToast(phase: .writeFailed)
                caption("Apagar sem permissão (RN14)")
                ProtoHealthSaveToast(phase: .deletedHealthKept)
            }
            .padding(20)
        }
        .background(PratoColor.background)
        .foregroundStyle(PratoColor.textPrimary)
        .preferredColorScheme(.dark)
    }

    private func caption(_ text: String) -> some View {
        Text(verbatim: text).font(.caption).foregroundStyle(PratoColor.textSecondary)
    }
}

/// Ring closing into the heart, on a loop (the "uau" of slice 2a).
private struct ProtoHeartMorphLoop: View {
    @State private var phase: ProtoToastPhase = .counting(UndoCountdown(startedAt: .now, duration: 2))

    var body: some View {
        ProtoHealthSaveToast(phase: phase)
            .padding(20)
            .frame(maxHeight: .infinity, alignment: .bottom)
            .background(PratoColor.background)
            .preferredColorScheme(.dark)
            .sensoryFeedback(.impact(weight: .light), trigger: phase == .inHealth)
            .task {
                while !Task.isCancelled {
                    phase = .counting(UndoCountdown(startedAt: .now, duration: 2))
                    try? await Task.sleep(for: .seconds(2))
                    phase = .writing
                    try? await Task.sleep(for: .milliseconds(400))
                    phase = .inHealth
                    try? await Task.sleep(for: .seconds(1.5))
                }
            }
    }
}

#Preview("Fases do toast") { ProtoToastGallery() }

#Preview("Anel vira coração (loop)") { ProtoHeartMorphLoop() }

#Preview("Toast, Dynamic Type XXXL") {
    ProtoToastGallery().dynamicTypeSize(.accessibility3)
}
