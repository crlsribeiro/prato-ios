import Core
import DesignSystem
import SwiftUI
import TipKit

/// One screen in three phases: choose foods (A), give the weight (B), get the number (C).
/// There is always one main action at the bottom.
struct PlateScreen: View {
    @State private var viewModel: PlateViewModel
    private let photoLink: PlatePhotoLink
    private let onCancel: () -> Void
    private let onSaved: (MealRecord) -> Void

    @State private var showsWeightSheet = false
    @State private var showsAddFood = false
    private let silentTip = SilentModeTip()
    private let portionTip = PortionTip()
    @AppStorage("plate.disclaimerSeen") private var disclaimerSeen = false
    /// 3b: after "Add weight" the link is gone, so VoiceOver moves to the ring (no announcement, RN7).
    @AccessibilityFocusState private var ringFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    init(
        viewModel: PlateViewModel,
        photoLink: PlatePhotoLink = PlatePhotoLink(),
        onCancel: @escaping () -> Void,
        onSaved: @escaping (MealRecord) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.photoLink = photoLink
        self.onCancel = onCancel
        self.onSaved = onSaved
    }

    /// At accessibility text sizes the action bar scrolls with the content instead of floating.
    private var actionBarFloats: Bool {
        !dynamicTypeSize.isAccessibilitySize
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            ScrollView {
                content
                    .padding(.horizontal, 20)
                    // Room for the floating bar; taller with "Skip weight" under the capsule.
                    .padding(.bottom, actionBarFloats ? (viewModel.canSkipWeight ? 190 : 120) : 24)
            }
            if actionBarFloats {
                actionBar
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 8)
                    .background {
                        // Content scrolls under the bar and fades out instead of colliding with the buttons.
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
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5), value: viewModel.phase)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.5), value: viewModel.state)
        .sensoryFeedback(.success, trigger: viewModel.successCount)
        .onChange(of: viewModel.state.value?.summary.confidence) { old, new in
            if old == .photo, new == .weighed { ringFocused = true }
        }
        .sheet(isPresented: $showsWeightSheet) {
            WeightSheet(initialGrams: viewModel.weighedGrams) { text in
                viewModel.submitWeight(text)
            }
        }
        .sheet(isPresented: $showsAddFood) {
            AddFoodSheet(
                foodsInGroup: viewModel.foods(in:),
                isSelected: viewModel.isSelected,
                onPick: viewModel.add
            )
        }
        .alert(Text(LocalizedStringKey(AppError.storageFailed.localizationKey)), isPresented: saveErrorIsShown) {
            Button("action.ok", role: .cancel) {}
        }
        .onChange(of: viewModel.savedMeal) { _, meal in
            guard let meal else { return }
            onSaved(meal)
        }
        .preferredColorScheme(.dark)
    }

    private var content: some View {
        VStack(spacing: 20) {
            PlateTopBar(thumbnailJPEG: viewModel.photo.thumbnailJPEG, photoLink: photoLink) {
                viewModel.cancel()
                onCancel()
            }
            numberBlock
            if let result = viewModel.state.value {
                resultDetails(result)
                if SilentModeTip.applies(after: viewModel.lastSpeechAction) {
                    TipView(silentTip)
                        .tipBackground(PratoColor.surface)
                }
            }
            if viewModel.showsWeightRow {
                weightRow
            }
            foodsSection
            if viewModel.state.value != nil, !disclaimerSeen {
                FirstUseNote { disclaimerSeen = true }
                    .transition(.opacity)
            }
            if !actionBarFloats {
                actionBar
            }
        }
    }

    // MARK: Number

    private var numberBlock: some View {
        VStack(spacing: 12) {
            if viewModel.phase == .choosing {
                Text("plate.title.choose")
                    .font(.title2.weight(.semibold))
                    .multilineTextAlignment(.center)
                    .accessibilityAddTraits(.isHeader)
            }
            ConfidenceRing(ringState)
                .accessibilityFocused($ringFocused)
            underRing
        }
    }

    private var ringState: ConfidenceRingState {
        switch viewModel.state {
        case let .loaded(result):
            switch result.summary.confidence {
            case .weighed: .weighed(kcal: result.summary.kcal, marginPercent: result.estimate.marginPercent)
            case .photo: .photo(low: result.summary.kcalLow, high: result.summary.kcalHigh)
            }
        case .failed:
            .failed
        case .idle, .loading, .empty:
            .awaiting
        }
    }

    @ViewBuilder
    private var underRing: some View {
        switch viewModel.state {
        case let .loaded(result):
            if result.summary.confidence == .photo {
                // RN4: the middle of the range, always with "~".
                Text("plate.rangeCenter \(result.summary.kcal)")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
                    .contentTransition(reduceMotion ? .opacity : .numericText(value: Double(result.summary.kcal)))
            }
            PlateBadgeRow(confidence: result.summary.confidence, canAddWeight: viewModel.canAddWeight) {
                showsWeightSheet = true
            }
            if result.summary.confidence == .weighed {
                Text("plate.margin.weighed \(result.estimate.marginPercent)")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
        case .failed:
            VStack(spacing: 4) {
                Text("plate.calcError.title")
                    .font(.headline)
                Text("plate.calcError.body")
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .multilineTextAlignment(.center)
        case .idle, .loading, .empty:
            Text(phaseHint)
                .font(.subheadline)
                .multilineTextAlignment(.center)
                .foregroundStyle(PratoColor.textSecondary)
        }
    }

    private func resultDetails(_ result: PlateViewModel.Result) -> some View {
        VStack(spacing: 12) {
            MacroTileStack(
                protein: result.summary.protein,
                carbs: result.summary.carbs,
                fat: result.summary.fat,
                isApproximate: result.summary.confidence == .photo
            )
            SpokenCaption(
                text: result.spokenText,
                style: SpokenCaptionStyle(
                    isSpeaking: viewModel.isSpeaking,
                    hasUnheardResult: viewModel.hasUnheardResult,
                    lastSpeechAction: viewModel.lastSpeechAction
                ),
                spokenRange: viewModel.spokenRange
            )
            if viewModel.showsPortionSection {
                PortionSection(viewModel: viewModel, tip: portionTip)
                    .padding(.top, 8)
                    .transition(.opacity)
            }
        }
        .transition(.opacity)
    }

    // MARK: Weight and foods

    private var weightRow: some View {
        Button {
            showsWeightSheet = true
        } label: {
            HStack {
                Label("plate.weight.label", systemImage: "scalemass")
                Spacer()
                if let grams = viewModel.weighedGrams {
                    Text("plate.weight.value \(grams.formatted(.number.locale(locale)))")
                        .contentTransition(.numericText(value: Double(grams)))
                } else {
                    Text("plate.weight.enter")
                        .foregroundStyle(PratoColor.accent)
                }
            }
            .padding(14)
            .frame(minHeight: 44)
            .background(PratoColor.surface, in: RoundedRectangle(cornerRadius: 16))
            .contentShape(RoundedRectangle(cornerRadius: 16))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
    }

    private var foodsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Text("plate.foods.title")
                if !viewModel.items.isEmpty {
                    Text(verbatim: "\(viewModel.items.count)")
                        .foregroundStyle(PratoColor.textSecondary)
                        .contentTransition(.numericText(value: Double(viewModel.items.count)))
                }
            }
            .font(.headline)
            .accessibilityElement(children: .combine)
            .accessibilityAddTraits(.isHeader)
            FoodChipGrid {
                ForEach(viewModel.gridFoods) { food in
                    PlateFoodChip(food: food, viewModel: viewModel)
                }
                MoreFoodChip { showsAddFood = true }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    // MARK: Action bar

    private var actionBar: some View {
        PlateActionBar(viewModel: viewModel, silentTip: silentTip) { showsWeightSheet = true }
    }

    private var saveErrorIsShown: Binding<Bool> {
        Binding(
            get: { viewModel.saveError != nil },
            set: { isShown in if !isShown { viewModel.saveError = nil } }
        )
    }
}

private extension PlateScreen {
    var phaseHint: LocalizedStringKey {
        if viewModel.phase == .choosing { return "plate.hint.chooseFoods" }
        return viewModel.estimateGoesFirst ? "plate.hint.estimateFirst" : "plate.hint.enterWeight"
    }
}
