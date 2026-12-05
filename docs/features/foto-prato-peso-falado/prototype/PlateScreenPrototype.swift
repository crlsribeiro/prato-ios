// Prototype only: the "Prato" screen (choose foods, weight, result) with fake data.
import DesignSystem
import SwiftUI

struct ProtoPlateScreen: View {
    var startWithSuggestions = false
    var simulateSilentMode = false
    /// Fatia 3: "Pular peso" shows the photo-only range.
    var skippedWeight = false
    var onCancel: () -> Void = {}
    var onConfirm: (ProtoResult) -> Void = { _ in }

    @State private var selected: Set<ProtoFood> = []
    @State private var suggested: Set<ProtoFood> = []
    @State private var grams: Int?
    @State private var showsWeightSheet = false
    @State private var hasUnheardChange = false
    @State private var confirmTrigger = false

    private var result: ProtoResult? {
        guard grams != nil || skippedWeight else { return nil }
        return ProtoData.result(for: selected, grams: grams)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            ScrollView {
                VStack(spacing: 20) {
                    topBar
                    numberBlock
                    if let result { macros(result) }
                    if let result { ProtoSpokenCaption(text: result.spokenText, didSpeak: !simulateSilentMode) }
                    weightRow
                    chips
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 120)
            }
            actionBar
        }
        .sheet(isPresented: $showsWeightSheet) {
            ProtoWeightSheet { value in
                withAnimation(.spring(duration: 0.6)) { grams = value }
                hasUnheardChange = false
            }
            .presentationDetents([.medium])
        }
        .sensoryFeedback(.success, trigger: result != nil)
        .onAppear(perform: applySuggestions)
        .preferredColorScheme(.dark)
    }

    private var topBar: some View {
        HStack {
            Button(action: onCancel) {
                Image(systemName: "xmark").frame(width: 44, height: 44).pratoGlass(in: Circle())
            }
            .accessibilityLabel(Text(verbatim: "Cancelar"))
            Spacer()
            Circle()
                .fill(LinearGradient(colors: [.orange, .brown], startPoint: .top, endPoint: .bottom))
                .frame(width: 48, height: 48)
                .accessibilityLabel(Text(verbatim: "Foto do prato"))
            Spacer()
            Color.clear.frame(width: 44, height: 44)
        }
        .foregroundStyle(PratoColor.textPrimary)
        .padding(.top, 8)
    }

    private var numberBlock: some View {
        VStack(spacing: 12) {
            if selected.isEmpty {
                Text(verbatim: "O que tem no prato?")
                    .font(.title2.weight(.semibold))
                    .foregroundStyle(PratoColor.textPrimary)
            }
            ProtoConfidenceRing(result: result)
            if let result {
                ProtoConfidenceBadge(confidence: result.confidence)
                Text(verbatim: result.confidence == .weighed ? "cerca de · ±15%" : "~\(result.kcal) no centro da faixa")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            } else {
                Text(verbatim: selected.isEmpty
                    ? "Escolha os alimentos e informe o peso para ver as calorias."
                    : "Informe o peso da balança para um número mais certo.")
                    .font(.subheadline)
                    .multilineTextAlignment(.center)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        }
    }

    private func macros(_ result: ProtoResult) -> some View {
        let approximate = result.confidence == .photo
        return HStack(spacing: 8) {
            ProtoMacroTile(title: "Proteína", grams: result.protein, approximate: approximate)
            ProtoMacroTile(title: "Carboidrato", grams: result.carbs, approximate: approximate)
            ProtoMacroTile(title: "Gordura", grams: result.fat, approximate: approximate)
        }
    }

    private var weightRow: some View {
        Button { showsWeightSheet = true } label: {
            HStack {
                Label { Text(verbatim: "Peso") } icon: { Image(systemName: "scalemass") }
                Spacer()
                Text(verbatim: grams.map { "\($0) g" } ?? (skippedWeight ? "Adicionar peso" : "Informar"))
                    .foregroundStyle(grams == nil ? PratoColor.accent : PratoColor.textPrimary)
            }
            .padding(14)
            .foregroundStyle(PratoColor.textPrimary)
            .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .opacity(selected.isEmpty ? 0 : 1)
    }

    private var chips: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(verbatim: "No prato · \(selected.count)")
                .font(.headline)
                .foregroundStyle(PratoColor.textPrimary)
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 110), spacing: 8)], alignment: .leading, spacing: 8) {
                ForEach(ProtoData.foods) { food in
                    ProtoFoodChip(
                        food: food,
                        isSelected: selected.contains(food),
                        isSuggested: suggested.contains(food)
                    ) { toggle(food) }
                }
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            if result != nil {
                Button { hasUnheardChange = false } label: {
                    Image(systemName: "speaker.wave.2.fill")
                        .frame(width: 56, height: 56)
                        .pratoGlass(in: Circle())
                        .overlay(alignment: .topTrailing) {
                            if hasUnheardChange { Circle().fill(PratoColor.accent).frame(width: 10, height: 10) }
                        }
                }
                .foregroundStyle(PratoColor.textPrimary)
                .accessibilityLabel(Text(verbatim: "Ouvir de novo"))
            }
            primaryButton
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 8)
    }

    @ViewBuilder
    private var primaryButton: some View {
        if selected.isEmpty {
            ProtoPrimaryButton(title: "Escolha o que tem no prato", isEnabled: false) {}
        } else if let result {
            ProtoPrimaryButton(title: "Confirmar") { onConfirm(result) }
        } else {
            ProtoPrimaryButton(title: "Informar peso") { showsWeightSheet = true }
        }
    }

    private func toggle(_ food: ProtoFood) {
        withAnimation(.snappy) {
            if selected.contains(food) {
                selected.remove(food)
            } else {
                selected.insert(food)
            }
            suggested.remove(food)
        }
        if result != nil { hasUnheardChange = true }
    }

    private func applySuggestions() {
        guard startWithSuggestions else { return }
        let picks = ProtoData.foods.filter { ["rice", "beans", "chicken"].contains($0.id) }
        selected = Set(picks)
        suggested = Set(picks)
    }
}

/// Weight entry sheet: grams or kilograms, conversion always visible, range check.
struct ProtoWeightSheet: View {
    var initialText = ""
    let onCalculate: (Int) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isFocused: Bool

    private var grams: Int? { ProtoData.grams(from: text) }
    private var isValid: Bool { grams.map(ProtoData.validRange.contains) ?? false }
    private var isOutOfRange: Bool { grams != nil && !isValid }

    var body: some View {
        VStack(spacing: 16) {
            Text(verbatim: "Peso da balança").font(.headline)
            TextField(text: $text, prompt: Text(verbatim: "0")) { Text(verbatim: "Peso") }
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .multilineTextAlignment(.center)
                .keyboardType(.decimalPad)
                .focused($isFocused)
            helper
            Text(verbatim: "Use o peso que aparece na balança, já sem o prato.")
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
            ProtoPrimaryButton(title: "Calcular", isEnabled: isValid) {
                guard let grams, isValid else { return }
                onCalculate(grams)
                dismiss()
            }
        }
        .padding(24)
        .foregroundStyle(PratoColor.textPrimary)
        .sensoryFeedback(.warning, trigger: isOutOfRange) { _, newValue in newValue }
        .onAppear {
            text = initialText
            isFocused = true
        }
    }

    @ViewBuilder
    private var helper: some View {
        if isOutOfRange, let grams {
            Label {
                Text(verbatim: grams > ProtoData.validRange.upperBound
                    ? "\(grams) g parece demais para um prato. Confira o peso."
                    : "Confira o peso: o Prato aceita de 50 g a 2 kg.")
            } icon: {
                Image(systemName: "exclamationmark.triangle.fill")
            }
            .font(.subheadline)
            .foregroundStyle(.orange)
        } else if let grams {
            Text(verbatim: "= \(grams) g")
                .font(.title3.weight(.semibold))
                .foregroundStyle(PratoColor.accent)
        } else {
            Text(verbatim: "Digite em gramas (482) ou quilos (0,482).")
                .font(.subheadline)
                .foregroundStyle(PratoColor.textSecondary)
        }
    }
}

#Preview("Fase A — escolher alimentos (fatia 1)") {
    ProtoPlateScreen()
}

#Preview("Sugestões da foto (fatia 1b)") {
    ProtoPlateScreen(startWithSuggestions: true)
}

#Preview("Só foto, sem peso (fatia 3)") {
    ProtoPlateScreen(startWithSuggestions: true, skippedWeight: true)
}

#Preview("Silencioso") {
    ProtoPlateScreen(startWithSuggestions: true, simulateSilentMode: true, skippedWeight: true)
}

#Preview("Peso em quilos") {
    ProtoWeightSheet(initialText: "0,482") { _ in }
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("Peso fora da faixa") {
    ProtoWeightSheet(initialText: "5000") { _ in }
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}
