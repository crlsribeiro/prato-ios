// Prototype only: visual components proposed in 02-design.md.
import DesignSystem
import SwiftUI

/// Dashed ring for "estimate from photo", solid accent ring for "real weight".
struct ProtoConfidenceRing: View {
    let result: ProtoResult?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isWeighed: Bool { result?.confidence == .weighed }

    var body: some View {
        ZStack {
            Circle()
                .stroke(
                    isWeighed ? PratoColor.accent : PratoColor.textSecondary,
                    style: StrokeStyle(lineWidth: 6, lineCap: .round, dash: isWeighed ? [1, 0] : [4, 8])
                )
            content
        }
        .frame(width: 168, height: 168)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6), value: result)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityText)
    }

    @ViewBuilder
    private var content: some View {
        if let result {
            VStack(spacing: 2) {
                Text(verbatim: isWeighed ? "\(result.kcal)" : "\(result.kcalLow)–\(result.kcalHigh)")
                    .font(.system(size: isWeighed ? 56 : 36, weight: .bold, design: .rounded))
                    .contentTransition(.numericText())
                    .minimumScaleFactor(0.6)
                    .lineLimit(1)
                Text(verbatim: "kcal")
                    .font(.title3)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .foregroundStyle(PratoColor.textPrimary)
            .padding(.horizontal, 16)
        } else {
            Text(verbatim: "?")
                .font(.system(size: 48, weight: .semibold, design: .rounded))
                .foregroundStyle(PratoColor.textSecondary)
        }
    }

    private var accessibilityText: Text {
        guard let result else { return Text(verbatim: "Sem resultado ainda") }
        return isWeighed
            ? Text(verbatim: "Cerca de \(result.kcal) calorias, com peso real, margem de 15 por cento")
            : Text(verbatim: "Entre \(result.kcalLow) e \(result.kcalHigh) calorias, estimativa pela foto")
    }
}

struct ProtoConfidenceBadge: View {
    let confidence: ProtoConfidence
    var compact = false

    var body: some View {
        Label {
            Text(verbatim: title)
        } icon: {
            Image(systemName: confidence == .weighed ? "scalemass.fill" : "camera.viewfinder")
        }
        .font(compact ? .caption.weight(.semibold) : .subheadline.weight(.semibold))
        .padding(.horizontal, compact ? 8 : 12)
        .padding(.vertical, compact ? 4 : 6)
        .foregroundStyle(confidence == .weighed ? PratoColor.onAccent : PratoColor.textSecondary)
        .background {
            if confidence == .weighed {
                Capsule().fill(PratoColor.accent)
            } else {
                Capsule().strokeBorder(PratoColor.textSecondary, lineWidth: 1)
            }
        }
    }

    private var title: String {
        switch (confidence, compact) {
        case (.weighed, false): "Com peso real"
        case (.weighed, true): "Peso real"
        case (.photo, false): "Estimativa pela foto"
        case (.photo, true): "Pela foto"
        }
    }
}

struct ProtoFoodChip: View {
    let food: ProtoFood
    let isSelected: Bool
    var isSuggested = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 6) {
                if isSelected {
                    Image(systemName: isSuggested ? "sparkles" : "checkmark")
                        .accessibilityHidden(true)
                }
                Text(verbatim: food.name)
            }
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14)
            .frame(minHeight: 44)
            .foregroundStyle(isSelected ? PratoColor.onAccent : PratoColor.textPrimary)
            .background {
                if isSelected {
                    Capsule().fill(PratoColor.accent)
                }
            }
            .pratoGlass()
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityHint(
            Text(verbatim: isSelected ? "Toque duas vezes para remover" : "Toque duas vezes para adicionar")
        )
    }
}

struct ProtoMacroTile: View {
    let title: String
    let grams: Int
    let approximate: Bool

    var body: some View {
        VStack(spacing: 4) {
            Text(verbatim: "\(approximate ? "~" : "")\(grams) g")
                .font(.title3.weight(.semibold))
                .contentTransition(.numericText())
                .foregroundStyle(PratoColor.textPrimary)
            Text(verbatim: title)
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(PratoColor.surfaceRaised, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }
}

/// Caption of what was (or would be) spoken. Hidden from VoiceOver: the announcement carries the text.
struct ProtoSpokenCaption: View {
    let text: String
    let didSpeak: Bool

    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: didSpeak ? "waveform" : "speaker.slash")
                .foregroundStyle(didSpeak ? PratoColor.accent : PratoColor.textSecondary)
                .symbolEffect(.variableColor.iterative, isActive: didSpeak)
            Text(verbatim: text)
                .font(.callout)
                .foregroundStyle(didSpeak ? PratoColor.textPrimary : PratoColor.textSecondary)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 18))
        .accessibilityHidden(true)
    }
}

struct ProtoPrimaryButton: View {
    let title: String
    var isEnabled = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(verbatim: title)
                .font(.headline)
                .frame(maxWidth: .infinity, minHeight: 56)
                .foregroundStyle(isEnabled ? PratoColor.onAccent : PratoColor.textSecondary)
                .background(
                    isEnabled ? PratoColor.accent : PratoColor.surfaceRaised,
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
        .disabled(!isEnabled)
    }
}

#Preview("Confidence levels") {
    let weighed = ProtoResult(kcal: 640, kcalLow: 450, kcalHigh: 830, protein: 38, carbs: 72, fat: 21,
                              confidence: .weighed)
    let photo = ProtoResult(kcal: 640, kcalLow: 520, kcalHigh: 760, protein: 38, carbs: 72, fat: 21,
                            confidence: .photo)
    return HStack(spacing: 24) {
        VStack(spacing: 12) {
            ProtoConfidenceRing(result: photo)
            ProtoConfidenceBadge(confidence: .photo)
        }
        VStack(spacing: 12) {
            ProtoConfidenceRing(result: weighed)
            ProtoConfidenceBadge(confidence: .weighed)
        }
    }
    .padding()
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
