import Core
import DesignSystem
import SwiftUI

/// Close button, the round photo thumbnail and a spacer that keeps the photo centered.
struct PlateTopBar: View {
    let thumbnailJPEG: Data?
    let onCancel: () -> Void

    var body: some View {
        HStack {
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.headline)
                    .frame(width: 44, height: 44)
                    .pratoGlass(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("plate.a11y.cancel"))
            Spacer()
            thumbnail
                .frame(width: 48, height: 48)
                .clipShape(Circle())
                .accessibilityElement()
                .accessibilityLabel(Text("plate.a11y.photo"))
                .accessibilityAddTraits(.isImage)
            Spacer()
            Color.clear
                .frame(width: 44, height: 44)
        }
        .padding(.top, 8)
    }

    @ViewBuilder
    private var thumbnail: some View {
        if let thumbnailJPEG, let image = UIImage(data: thumbnailJPEG) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            Circle()
                .fill(PratoColor.surfaceRaised)
                .overlay {
                    Image(systemName: "fork.knife")
                        .foregroundStyle(PratoColor.textSecondary)
                }
        }
    }
}

/// A food chip of the plate grid, with the portion menu (touch and hold) and the same
/// choice as VoiceOver actions.
struct PlateFoodChip: View {
    let food: Food
    let viewModel: PlateViewModel

    private var isSelected: Bool {
        viewModel.isSelected(food.id)
    }

    private var state: FoodChipState {
        if viewModel.problemFood == food.id { return .problem }
        return isSelected ? .selected : .unselected
    }

    var body: some View {
        FoodChip(LocalizedStringKey(food.nameKey), state: state) {
            viewModel.toggle(food.id)
        }
        .contextMenu {
            if isSelected {
                Picker(selection: portion) {
                    ForEach(Portion.allCases, id: \.self) { portion in
                        Text(LocalizedStringKey(Self.titleKey(for: portion))).tag(portion)
                    }
                } label: {
                    Text("plate.portion.title")
                }
            }
        }
        .accessibilityActions {
            if isSelected {
                ForEach(Portion.allCases, id: \.self) { portion in
                    Button(LocalizedStringKey(Self.titleKey(for: portion))) {
                        viewModel.setPortion(portion, for: food.id)
                    }
                }
            }
        }
    }

    private var portion: Binding<Portion> {
        Binding(
            get: { viewModel.portion(of: food.id) ?? .normal },
            set: { viewModel.setPortion($0, for: food.id) }
        )
    }

    static func titleKey(for portion: Portion) -> String {
        "plate.portion.\(portion.rawValue)"
    }
}

/// "Listen again": becomes "Stop" while talking; a green dot means there are new numbers.
struct ReplayButton: View {
    let isSpeaking: Bool
    let hasUnheardResult: Bool
    let action: () -> Void

    @ScaledMetric(relativeTo: .headline) private var size = 56.0

    var body: some View {
        Button(action: action) {
            Image(systemName: isSpeaking ? "stop.fill" : "speaker.wave.2.fill")
                .font(.title3)
                .contentTransition(.symbolEffect(.replace))
                .frame(width: size, height: size)
                .pratoGlass(in: Circle())
                .overlay(alignment: .topTrailing) {
                    if hasUnheardResult {
                        Circle()
                            .fill(PratoColor.accent)
                            .frame(width: 12, height: 12)
                            .transition(.scale.combined(with: .opacity))
                    }
                }
        }
        .buttonStyle(.plain)
        .foregroundStyle(PratoColor.textPrimary)
        .accessibilityLabel(Text(isSpeaking ? "speech.stop" : "speech.replay"))
        .accessibilityValue(hasUnheardResult ? Text("speech.a11y.newResult") : Text(verbatim: ""))
    }
}
