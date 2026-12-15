// Prototype only: the Plate screen with "Pular peso" (3a), "Adicionar peso" (3b) and the habit order (3c).
// Fake numbers, no speech, no persistence. Texts are literal here; the app uses the String Catalog.
import DesignSystem
import SwiftUI

enum ProtoSkipStage: Equatable {
    case choosing, needsWeight, photo, weighed, failed
}

struct ProtoSkipPlateConfig {
    /// `skipWeight` flag (Dev YES, QA NO, Prod NO).
    var flagOn = true
    /// 3c: the last 3 confirmed meals were photo-only.
    var habitInverted = false
    /// 3c: first time the order is inverted (one-time line above the buttons).
    var showsHabitNote = false
    /// First photo-only result ever (tip in "Quanto de cada").
    var showsPortionTip = true
    /// Silent mode without headphones: caption with speaker.slash, no voice.
    var silent = false
    var foods: [ProtoSkipFood] = []
    var skipped = false
    var grams: Int?
}

struct ProtoSkipPlateScreen: View {
    var config = ProtoSkipPlateConfig()
    var onCancel: () -> Void = {}
    var onConfirm: (ProtoSkipResult) -> Void = { _ in }

    @State private var selected: [ProtoSkipFood] = []
    @State private var portions: [ProtoSkipFood: ProtoPortion] = [:]
    @State private var skipped = false
    @State private var grams: Int?
    @State private var hasUnheard = false
    @State private var showsWeightSheet = false
    @State private var showsPortionTip = true
    @State private var showsHabitNote = false
    @State private var resultTrigger = 0

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize

    private var stage: ProtoSkipStage {
        if selected.isEmpty { return .choosing }
        if grams != nil { return .weighed }
        guard skipped else { return .needsWeight }
        return selected.contains(where: \.isBroken) ? .failed : .photo
    }

    private var plate: [ProtoSkipFood: ProtoPortion] {
        Dictionary(uniqueKeysWithValues: selected.map { ($0, portions[$0] ?? .normal) })
    }

    private var result: ProtoSkipResult? {
        switch stage {
        case .photo: ProtoSkipData.photoResult(plate)
        case .weighed: grams.map { ProtoSkipData.weighedResult(plate, grams: $0) }
        case .choosing, .needsWeight, .failed: nil
        }
    }

    private var barFloats: Bool { !typeSize.isAccessibilitySize }

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            ScrollView {
                content
                    .padding(.horizontal, 20)
                    .padding(.bottom, barFloats ? 190 : 24)
            }
            if barFloats {
                actionBar
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 8)
                    .background {
                        LinearGradient(
                            stops: [
                                .init(color: PratoColor.background.opacity(0), location: 0),
                                .init(color: PratoColor.background, location: 0.35)
                            ],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        .ignoresSafeArea()
                    }
            }
        }
        .foregroundStyle(PratoColor.textPrimary)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5), value: stage)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5), value: result)
        .sensoryFeedback(.success, trigger: resultTrigger)
        .sheet(isPresented: $showsWeightSheet) {
            ProtoSkipWeightSheet { value in
                let wasShowingResult = result != nil
                grams = value
                if wasShowingResult { hasUnheard = true } else { resultTrigger += 1 }
            }
            .presentationDetents([.medium])
        }
        .onAppear(perform: apply)
        .preferredColorScheme(.dark)
    }

    private func apply() {
        selected = config.foods
        skipped = config.skipped
        grams = config.grams
        showsPortionTip = config.showsPortionTip
        showsHabitNote = config.showsHabitNote
    }

    private var content: some View {
        VStack(spacing: 20) {
            topBar
            numberBlock
            if let result {
                MacroTileStack(
                    protein: result.protein, carbs: result.carbs, fat: result.fat,
                    isApproximate: result.level == .photo
                )
                caption(result)
            }
            if stage == .photo {
                ProtoPortionSection(
                    foods: selected,
                    portions: portionsBinding,
                    showsFirstTimeTip: showsPortionTip
                ) { showsPortionTip = false }
                .transition(.opacity)
            }
            if stage == .weighed || (stage == .needsWeight && !config.flagOn) {
                weightRow
            }
            chips
            if !barFloats { actionBar }
        }
    }

    private var portionsBinding: Binding<[ProtoSkipFood: ProtoPortion]> {
        Binding(
            get: { portions },
            set: { newValue in
                portions = newValue
                hasUnheard = true // RN6 / RN11: recalculates, never speaks again.
            }
        )
    }

    // MARK: Top bar and number

    private var topBar: some View {
        HStack {
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .pratoGlass(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text(verbatim: "Cancelar"))
            Spacer()
            Circle()
                .fill(LinearGradient(colors: [.orange, .brown], startPoint: .top, endPoint: .bottom))
                .frame(width: 48, height: 48)
                .accessibilityLabel(Text(verbatim: "Foto do prato"))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .padding(.top, 8)
    }

    private var ringState: ConfidenceRingState {
        switch stage {
        case .failed: .failed
        case .photo, .weighed: result?.ringState ?? .awaiting
        case .choosing, .needsWeight: .awaiting
        }
    }

    private var numberBlock: some View {
        VStack(spacing: 12) {
            if stage == .choosing {
                Text(verbatim: "O que tem no prato?")
                    .font(.title2.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
            }
            ConfidenceRing(ringState)
            underRing
        }
    }

    @ViewBuilder
    private var underRing: some View {
        switch stage {
        case .photo:
            if let result {
                Text(verbatim: "~\(result.kcal) no centro da faixa")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(result.kcal)))
                badgeRow(level: .photo)
            }
        case .weighed:
            badgeRow(level: .weighed)
            Text(verbatim: "cerca de · ±15%")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
        case .failed:
            VStack(spacing: 4) {
                Text(verbatim: "Não consegui calcular este prato.").font(.headline)
                Text(verbatim: "Tire o alimento marcado ou tente de novo.")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .multilineTextAlignment(.center)
        case .choosing:
            hint("Escolha os alimentos e informe o peso para ver as calorias.")
        case .needsWeight:
            hint(
                config.flagOn && config.habitInverted
                    ? "Sem balança, eu estimo pela porção de cada alimento."
                    : "Informe o peso da balança para um número mais certo."
            )
        }
    }

    private func hint(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.subheadline)
            .multilineTextAlignment(.center)
            .foregroundStyle(PratoColor.textSecondary)
    }

    /// Photo: outlined badge + "Adicionar peso" (3b). Weighed: filled badge + the weight.
    private func badgeRow(level: ConfidenceLevel) -> some View {
        HStack(spacing: 12) {
            ConfidenceBadge(level)
                .id(level)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
            if level == .photo {
                Button {
                    showsWeightSheet = true
                } label: {
                    Label {
                        Text(verbatim: "Adicionar peso")
                    } icon: {
                        Image(systemName: "scalemass")
                    }
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .frame(minHeight: 44)
                }
                .buttonStyle(.plain)
                .accessibilityHint(Text(verbatim: "Abre o peso da balança para um número mais certo."))
            }
        }
    }

    private func caption(_ result: ProtoSkipResult) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: config.silent ? "speaker.slash" : (hasUnheard ? "arrow.clockwise" : "waveform"))
                .foregroundStyle(PratoColor.textSecondary)
            Text(verbatim: result.spokenText)
                .font(.callout)
                .foregroundStyle(config.silent ? PratoColor.textSecondary : PratoColor.textPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(14)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
        .accessibilityHidden(true)
    }

    // MARK: Weight row and chips

    private var weightRow: some View {
        Button {
            showsWeightSheet = true
        } label: {
            HStack {
                Label(title: { Text(verbatim: "Peso") }, icon: { Image(systemName: "scalemass") })
                Spacer()
                if let grams {
                    Text(verbatim: "\(grams) g")
                        .contentTransition(.numericText(value: Double(grams)))
                } else {
                    Text(verbatim: "Informar").foregroundStyle(PratoColor.accent)
                }
            }
            .padding(14)
            .frame(minHeight: 44)
            .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text(verbatim: "No prato")
                if !selected.isEmpty {
                    Text(verbatim: "\(selected.count)").foregroundStyle(PratoColor.textSecondary)
                }
            }
            .font(.headline)
            .accessibilityAddTraits(.isHeader)
            FoodChipGrid {
                ForEach(ProtoSkipData.grid) { food in
                    FoodChip(LocalizedStringKey(food.name), state: chipState(food)) { toggle(food) }
                }
                MoreFoodChip {}
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func chipState(_ food: ProtoSkipFood) -> FoodChipState {
        guard selected.contains(food) else { return .unselected }
        return stage == .failed && food.isBroken ? .problem : .selected
    }

    private func toggle(_ food: ProtoSkipFood) {
        let hadResult = result != nil
        if let index = selected.firstIndex(of: food) {
            selected.remove(at: index)
        } else {
            selected.append(food)
        }
        if selected.isEmpty {
            // Removing every chip goes back to "O que tem no prato?" and forgets the skip.
            skipped = false
            hasUnheard = false
        } else if hadResult {
            hasUnheard = true
        }
    }

    // MARK: Action bar

    private var actionBar: some View {
        VStack(spacing: 4) {
            if stage == .needsWeight, config.flagOn, config.habitInverted, showsHabitNote {
                habitNote
            }
            HStack(spacing: 10) {
                if result != nil { replayButton }
                primaryButton
            }
            secondaryButton
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch stage {
        case .choosing:
            PrimaryActionButton("Escolha o que tem no prato") {}
                .disabled(true)
        case .needsWeight:
            if config.flagOn, config.habitInverted {
                PrimaryActionButton("Ver estimativa", systemImage: "camera.viewfinder", action: skip)
            } else {
                PrimaryActionButton("Informar peso", systemImage: "scalemass") { showsWeightSheet = true }
            }
        case .photo, .weighed:
            PrimaryActionButton("Confirmar") {
                if let result { onConfirm(result) }
            }
        case .failed:
            PrimaryActionButton("Tentar de novo") {}
        }
    }

    /// Text button under the main one. Only in phase B with the flag on; never disappears (RN8).
    @ViewBuilder
    private var secondaryButton: some View {
        if stage == .needsWeight, config.flagOn {
            Button {
                if config.habitInverted { showsWeightSheet = true } else { skip() }
            } label: {
                Text(verbatim: config.habitInverted ? "Informar peso" : "Pular peso")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(
                Text(verbatim: config.habitInverted ? "Abre o peso da balança." : "Mostra uma faixa estimada, sem peso.")
            )
        }
    }

    private var habitNote: some View {
        HStack(spacing: 8) {
            Image(systemName: "sparkles").foregroundStyle(PratoColor.accent)
            Text(verbatim: "Deixei a estimativa na frente: você tem pulado o peso.")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 6)
        .accessibilityElement(children: .combine)
    }

    private func skip() {
        showsHabitNote = false
        skipped = true
        if !selected.contains(where: \.isBroken) { resultTrigger += 1 }
    }

    private var replayButton: some View {
        Button {
            hasUnheard = false
        } label: {
            Image(systemName: "speaker.wave.2.fill")
                .font(.title3)
                .frame(width: 56, height: 56)
                .pratoGlass(in: Circle())
                .overlay(alignment: .topTrailing) {
                    if hasUnheard {
                        Circle().fill(PratoColor.accent).frame(width: 12, height: 12)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text(verbatim: "Ouvir de novo"))
        .accessibilityValue(Text(verbatim: hasUnheard ? "novo resultado" : ""))
    }
}

/// Minimal weight sheet: grams or kilograms, 50 g to 2 kg (RN6 of the product).
struct ProtoSkipWeightSheet: View {
    var onCalculate: (Int) -> Void

    @State private var text = ""
    @Environment(\.dismiss) private var dismiss

    private var grams: Int? {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value > 0 else { return nil }
        return value < 10 ? Int((value * 1000).rounded()) : Int(value.rounded())
    }

    private var isValid: Bool { grams.map { (50...2000).contains($0) } ?? false }

    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: "Peso da balança").font(.headline)
            TextField(text: $text, prompt: Text(verbatim: "0")) { Text(verbatim: "Peso") }
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
                .keyboardType(.decimalPad)
            feedback
            PrimaryActionButton("Calcular") {
                if let grams { onCalculate(grams) }
                dismiss()
            }
            .disabled(!isValid)
        }
        .padding(24)
        .presentationBackground(.ultraThinMaterial)
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var feedback: some View {
        if let grams, !isValid {
            Label {
                Text(
                    verbatim: grams > 2000
                        ? "\(grams.formatted()) g parece demais para um prato. Confira o peso."
                        : "Confira o peso: o Prato aceita de 50 g a 2 kg."
                )
            } icon: {
                Image(systemName: "exclamationmark.triangle")
            }
            .font(.footnote)
            .foregroundStyle(PratoColor.warning)
        } else if let grams {
            Text(verbatim: "= \(grams) g").foregroundStyle(PratoColor.accent)
        } else {
            Text(verbatim: "Digite em gramas (482) ou quilos (0,482).")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
        }
    }
}

// MARK: - Previews

private let threeFoods = [ProtoSkipData.rice, ProtoSkipData.beans, ProtoSkipData.chicken]

#Preview("Fase B · padrão (flag ligada)") {
    ProtoSkipPlateScreen(config: .init(foods: threeFoods))
}

#Preview("Fase B · flag desligada") {
    ProtoSkipPlateScreen(config: .init(flagOn: false, foods: threeFoods))
}

#Preview("Fase B · hábito (3c), primeira vez") {
    ProtoSkipPlateScreen(config: .init(habitInverted: true, showsHabitNote: true, foods: threeFoods))
}

#Preview("Faixa · primeira vez (dica)") {
    ProtoSkipPlateScreen(config: .init(foods: threeFoods, skipped: true))
}

#Preview("Faixa · silencioso") {
    ProtoSkipPlateScreen(config: .init(showsPortionTip: false, silent: true, foods: threeFoods, skipped: true))
}

#Preview("Erro de cálculo") {
    ProtoSkipPlateScreen(
        config: .init(foods: [ProtoSkipData.rice, ProtoSkipData.grid[11]], skipped: true)
    )
}

#Preview("Com peso real (depois de Adicionar peso)") {
    ProtoSkipPlateScreen(config: .init(foods: threeFoods, skipped: true, grams: 482))
}

#Preview("Faixa · Dynamic Type AX3") {
    ProtoSkipPlateScreen(config: .init(showsPortionTip: false, foods: threeFoods, skipped: true))
        .dynamicTypeSize(.accessibility3)
}
