// Prototype only: the day list mixing weighed and photo-only meals, the save toast phases
// (unchanged from slice 2) on a photo-only meal, and the navigable flow plate → today.
import DesignSystem
import SwiftUI

/// Save toast phases from slice 2, reused as is for photo-only meals.
enum ProtoSkipToastPhase: Equatable {
    case none
    case waitingForPermission
    case counting
    case writing
    case inHealth
    case healthOff
    case writeFailed
}

struct ProtoSkipToday: View {
    var meals: [ProtoDayMeal] = [ProtoDayMeal.dinnerPhoto, ProtoDayMeal.lunchWeighed]
    var toast: ProtoSkipToastPhase = .none
    var onCamera: () -> Void = {}

    @State private var startedAt = Date()

    private var total: Int { meals.reduce(0) { $0 + $1.kcal } }
    private var includesEstimates: Bool { meals.contains { $0.level == .photo } }

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    Text(verbatim: "Hoje")
                        .font(.largeTitle.bold())
                        .accessibilityAddTraits(.isHeader)
                    summary
                    VStack(spacing: 0) {
                        ForEach(meals) { meal in
                            row(meal)
                            Divider().overlay(PratoColor.surfaceRaised)
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 180)
            }
            VStack(spacing: 12) {
                toastView
                Button(action: onCamera) {
                    Label(title: { Text(verbatim: "Fotografar prato") }, icon: { Image(systemName: "camera.fill") })
                }
                .buttonStyle(PrimaryActionButtonStyle())
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 8)
        }
        .foregroundStyle(PratoColor.textPrimary)
        .preferredColorScheme(.dark)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(verbatim: includesEstimates ? "~\(total.formatted()) kcal" : "\(total.formatted()) kcal")
                .font(.system(size: 44, weight: .bold, design: .rounded))
                .contentTransition(.numericText(value: Double(total)))
            if includesEstimates {
                Label {
                    Text(verbatim: "inclui estimativas pela foto")
                } icon: {
                    Image(systemName: "camera.viewfinder")
                }
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
            }
            MacroTileStack(
                protein: meals.reduce(0) { $0 + $1.protein },
                carbs: meals.reduce(0) { $0 + $1.carbs },
                fat: meals.reduce(0) { $0 + $1.fat },
                isApproximate: includesEstimates
            )
        }
        .accessibilityElement(children: .combine)
    }

    private func row(_ meal: ProtoDayMeal) -> some View {
        HStack(spacing: 12) {
            Circle()
                .fill(LinearGradient(colors: [.orange, .brown], startPoint: .top, endPoint: .bottom))
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: meal.time)
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
                Text(verbatim: meal.level == .photo ? "\(meal.low)–\(meal.high) kcal" : "\(meal.kcal) kcal")
                    .font(.headline)
            }
            Spacer(minLength: 8)
            ConfidenceBadge(meal.level, size: .compact)
        }
        .padding(.vertical, 8)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(
            Text(
                verbatim: meal.level == .photo
                    ? "\(meal.time), estimativa pela foto, entre \(meal.low) e \(meal.high) calorias."
                    : "\(meal.time), \(meal.kcal) calorias, peso real."
            )
        )
    }

    @ViewBuilder
    private var toastView: some View {
        switch toast {
        case .none:
            EmptyView()
        case .waitingForPermission:
            UndoToast(
                message: Text(verbatim: "Refeição salva."),
                detail: Text(verbatim: "Pedindo acesso ao Apple Saúde…"),
                leading: .waiting(),
                actions: [ToastAction("Desfazer") {}]
            )
        case .counting:
            UndoToast(
                message: Text(verbatim: "Refeição salva."),
                leading: .countdown(UndoCountdown(startedAt: startedAt)),
                actions: [ToastAction("Desfazer") {}]
            )
        case .writing:
            UndoToast(
                message: Text(verbatim: "Refeição salva."),
                leading: .symbol(name: "heart", tint: .textSecondary, effect: .pulse)
            )
        case .inHealth:
            UndoToast(
                message: Text(verbatim: "No Apple Saúde"),
                leading: .symbol(name: "heart.fill", tint: .healthHeart, effect: .bounce)
            )
        case .healthOff:
            UndoToast(
                message: Text(verbatim: "Refeição salva no Prato."),
                detail: Text(verbatim: "O Apple Saúde está desligado para o Prato."),
                leading: .countdown(UndoCountdown(startedAt: startedAt)),
                actions: [ToastAction("Desfazer") {}, ToastAction("Ajustes") {}]
            )
        case .writeFailed:
            UndoToast(
                message: Text(verbatim: "Refeição salva no Prato."),
                detail: Text(verbatim: "Não consegui gravar no Apple Saúde agora; tento de novo depois."),
                leading: .symbol(name: "arrow.clockwise.heart", tint: .warning, effect: .none)
            )
        }
    }
}

/// Plate (phase B) → "Pular peso" → range → Confirmar → Hoje with the toast phases.
struct ProtoSkipFlow: View {
    var startOnToday = false

    @State private var onToday = false
    @State private var meals: [ProtoDayMeal] = [ProtoDayMeal.lunchWeighed]
    @State private var toast: ProtoSkipToastPhase = .none
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        Group {
            if onToday {
                ProtoSkipToday(meals: meals, toast: toast) {
                    toast = .none
                    onToday = false
                }
                .transition(.opacity)
            } else {
                ProtoSkipPlateScreen(
                    config: .init(foods: [ProtoSkipData.rice, ProtoSkipData.beans, ProtoSkipData.chicken]),
                    onConfirm: { result in confirm(result) }
                )
                .transition(.opacity)
            }
        }
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5), value: onToday)
        .onAppear { onToday = startOnToday }
    }

    private func confirm(_ result: ProtoSkipResult) {
        let meal = ProtoDayMeal(
            time: "20:15", level: result.level, kcal: result.kcal, low: result.low, high: result.high,
            protein: result.protein, carbs: result.carbs, fat: result.fat
        )
        meals.insert(meal, at: 0)
        onToday = true
        toast = .counting
        Task { @MainActor in
            try? await Task.sleep(for: .seconds(5))
            toast = .writing
            try? await Task.sleep(for: .seconds(0.8))
            toast = .inHealth
            try? await Task.sleep(for: .seconds(1.5))
            toast = .none
        }
    }
}

// MARK: - Previews

#Preview("Fluxo navegável (Pular peso → Hoje)") {
    ProtoSkipFlow()
}

#Preview("Hoje · peso real + pela foto") {
    ProtoSkipToday()
}

#Preview("Hoje · só com peso (sem ~)") {
    ProtoSkipToday(meals: [ProtoDayMeal.lunchWeighed])
}

#Preview("Hoje · três refeições, duas pela foto") {
    ProtoSkipToday(meals: [ProtoDayMeal.dinnerPhoto, ProtoDayMeal.snackPhoto, ProtoDayMeal.lunchWeighed])
}

#Preview("Toast · esperando a permissão (1ª vez)") {
    ProtoSkipToday(toast: .waitingForPermission)
}

#Preview("Toast · contando") {
    ProtoSkipToday(toast: .counting)
}

#Preview("Toast · No Apple Saúde") {
    ProtoSkipToday(toast: .inHealth)
}

#Preview("Toast · Saúde desligado") {
    ProtoSkipToday(toast: .healthOff)
}

#Preview("Toast · falhou") {
    ProtoSkipToday(toast: .writeFailed)
}

#Preview("Hoje · Dynamic Type AX3") {
    ProtoSkipToday(toast: .counting)
        .dynamicTypeSize(.accessibility3)
}
