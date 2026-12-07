import Core
import DesignSystem
import SwiftUI
import TipKit

/// One screen in three phases: choose foods (A), give the weight (B), get the number (C).
/// There is always one main action at the bottom.
struct PlateScreen: View {
    @State private var viewModel: PlateViewModel
    private let onCancel: () -> Void
    private let onSaved: (MealRecord) -> Void

    @State private var showsWeightSheet = false
    @State private var showsAddFood = false
    private let silentTip = SilentModeTip()
    @AppStorage("plate.disclaimerSeen") private var disclaimerSeen = false
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.locale) private var locale

    init(viewModel: PlateViewModel, onCancel: @escaping () -> Void, onSaved: @escaping (MealRecord) -> Void) {
        _viewModel = State(initialValue: viewModel)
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
                    .padding(.bottom, actionBarFloats ? 120 : 24)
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
            PlateTopBar(thumbnailJPEG: viewModel.photo.thumbnailJPEG) {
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
            if viewModel.phase != .choosing {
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
            ConfidenceBadge(result.summary.confidence == .weighed ? .weighed : .photo)
                .transition(reduceMotion ? .opacity : .scale(scale: 0.9).combined(with: .opacity))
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
            Text(viewModel.phase == .choosing ? "plate.hint.chooseFoods" : "plate.hint.enterWeight")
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
        HStack(spacing: 10) {
            if viewModel.state.value != nil {
                ReplayButton(
                    isSpeaking: viewModel.isSpeaking,
                    hasUnheardResult: viewModel.hasUnheardResult
                ) {
                    silentTip.invalidate(reason: .actionPerformed)
                    viewModel.replay()
                }
            }
            primaryButton
        }
    }

    @ViewBuilder
    private var primaryButton: some View {
        switch viewModel.phase {
        case .choosing:
            PrimaryActionButton("plate.cta.chooseFirst") {}
                .disabled(true)
        case .needsWeight:
            PrimaryActionButton("plate.cta.enterWeight", systemImage: "scalemass") { showsWeightSheet = true }
        case .result:
            if viewModel.state.error != nil {
                PrimaryActionButton("action.tryAgain", action: viewModel.retry)
            } else {
                PrimaryActionButton("plate.cta.confirm", action: viewModel.confirm)
            }
        }
    }

    private var saveErrorIsShown: Binding<Bool> {
        Binding(
            get: { viewModel.saveError != nil },
            set: { isShown in if !isShown { viewModel.saveError = nil } }
        )
    }
}
