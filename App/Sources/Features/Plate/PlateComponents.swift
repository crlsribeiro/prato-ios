import Core
import DesignSystem
import SwiftUI

/// What the photo of the plate needs to fly to the home.
struct PlatePhotoLink {
    /// On its way, drawn above.
    var isAway = false
    var onFrame: (CGRect) -> Void = { _ in }
}

/// Close button, the round photo thumbnail and a spacer that keeps the photo centered.
struct PlateTopBar: View {
    let thumbnailJPEG: Data?
    let photoLink: PlatePhotoLink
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
                .opacity(photoLink.isAway ? 0 : 1)
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { photoLink.onFrame($0) }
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

/// The confidence badge and, on a photo-only result, "Adicionar peso" next to it (3b, RN7).
/// At accessibility sizes the link goes under the badge instead of truncating.
struct PlateBadgeRow: View {
    let confidence: Confidence
    let canAddWeight: Bool
    let onAddWeight: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) { content }
            VStack(spacing: 4) { content }
        }
    }

    @ViewBuilder
    private var content: some View {
        ConfidenceBadge(confidence == .weighed ? .weighed : .photo)
            .id(confidence)
            // The outlined badge turns into the filled one with a small spring.
            .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
        if canAddWeight {
            Button(action: onAddWeight) {
                Label("plate.weight.add", systemImage: "scalemass")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PratoColor.accent)
                    .frame(minHeight: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("plate.a11y.addWeight.hint"))
            .transition(.opacity)
        }
    }
}
