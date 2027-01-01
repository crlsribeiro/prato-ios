import Core
import DesignSystem
import SwiftUI
import TipKit

/// From the photo to the calories: the permission, the wait with the photo itself, the result, or one card with
/// what went wrong. The photo stays on top the whole time.
struct PhotoPlateScreen: View {
    @State private var viewModel: PhotoPlateViewModel
    private let photoLink: PlatePhotoLink
    /// Back to the camera.
    private let onCancel: () -> Void
    /// To the home, with nothing saved.
    private let onClose: () -> Void
    private let onSaved: (MealRecord) -> Void

    @State private var showsList = false
    private let silentTip = SilentModeTip()
    @AppStorage("plate.disclaimerSeen") private var disclaimerSeen = false
    @AccessibilityFocusState private var resultFocused: Bool
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(
        viewModel: PhotoPlateViewModel,
        photoLink: PlatePhotoLink = PlatePhotoLink(),
        onCancel: @escaping () -> Void,
        onClose: @escaping () -> Void,
        onSaved: @escaping (MealRecord) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.photoLink = photoLink
        self.onCancel = onCancel
        self.onClose = onClose
        self.onSaved = onSaved
    }

    private var isResult: Bool { viewModel.phase == .result }

    /// At accessibility text sizes the action bar scrolls with the content instead of floating.
    private var barFloats: Bool { !dynamicTypeSize.isAccessibilitySize }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                PhotoHeader(photo: viewModel.photo, phase: viewModel.phase, photoLink: photoLink) {
                    viewModel.cancel()
                    onCancel()
                }
                content
                    .transition(.opacity)
                if isResult, !barFloats { actionBar }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollBounceBehavior(.basedOnSize)
        .coversStatusBar()
        .safeAreaInset(edge: .bottom, spacing: 0) {
            if isResult, barFloats {
                actionBar
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 8)
                    .background { PratoColor.background.ignoresSafeArea() }
                    .transition(.opacity)
            }
        }
        .background { PratoColor.background.ignoresSafeArea() }
        .foregroundStyle(PratoColor.textPrimary)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.6), value: viewModel.phase)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: viewModel.foods)
        .sensoryFeedback(.success, trigger: viewModel.successCount)
        .sheet(isPresented: $showsList) {
            FoodSearchSheet(
                foods: viewModel.environment.table.foods,
                language: viewModel.environment.language,
                onPick: viewModel.add
            )
        }
        .alert(Text(LocalizedStringKey(AppError.storageFailed.localizationKey)), isPresented: saveErrorIsShown) {
            Button("action.ok", role: .cancel) {}
        }
        .onAppear(perform: viewModel.start)
        .task(id: isResult) { await focusResult() }
        .onChange(of: viewModel.savedMeal) { _, meal in
            if let meal { onSaved(meal) }
        }
        .onChange(of: viewModel.exampleEnded) { onClose() }
        .preferredColorScheme(.dark)
    }

    @ViewBuilder
    private var content: some View {
        switch viewModel.phase {
        case .asking:
            PermissionCard(
                systemImage: "paperplane",
                title: Text("photo.permission.title"),
                message: Text("photo.permission.body"),
                primary: .init("photo.permission.send", handler: viewModel.allowSending),
                secondary: .init("photo.permission.notNow", handler: viewModel.refuseSending)
            )
        case let .waiting(wait):
            Text(LocalizedStringKey("photo.waiting.\(wait.rawValue)" as String))
                .font(.title3.weight(.semibold))
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .id(wait)
                .transition(.opacity)
        case let .problem(problem):
            PermissionCard(
                systemImage: problem.systemImage,
                title: Text(LocalizedStringKey(problem.titleKey)),
                message: Text(LocalizedStringKey(problem.bodyKey)),
                primary: action(problem.waysOut.main),
                secondary: action(problem.waysOut.other)
            )
        case .result:
            result
        }
    }

    private var result: some View {
        VStack(spacing: 20) {
            if viewModel.isExample {
                PhotoExampleNote()
                    .accessibilityFocused($resultFocused)
                PhotoNumber(summary: viewModel.summary)
            } else {
                PhotoNumber(summary: viewModel.summary)
                    .accessibilityFocused($resultFocused)
            }
            MacroTileStack(
                protein: viewModel.summary.protein,
                carbs: viewModel.summary.carbs,
                fat: viewModel.summary.fat,
                isApproximate: true
            )
            PhotoFoods(viewModel: viewModel) { showsList = true }
            SpokenCaption(
                text: viewModel.spokenText,
                style: SpokenCaptionStyle(
                    isSpeaking: viewModel.isSpeaking,
                    hasUnheardResult: viewModel.hasUnheardResult,
                    lastSpeechAction: viewModel.lastSpeechAction
                ),
                spokenRange: viewModel.spokenRange
            )
            if SilentModeTip.applies(after: viewModel.lastSpeechAction) {
                TipView(silentTip)
                    .tipBackground(PratoColor.surface)
            }
            if !viewModel.isExample, !disclaimerSeen {
                FirstUseNote { disclaimerSeen = true }
                    .transition(.opacity)
            }
        }
    }

    private var actionBar: some View {
        HStack(spacing: 10) {
            ReplayButton(isSpeaking: viewModel.isSpeaking, hasUnheardResult: viewModel.hasUnheardResult) {
                silentTip.invalidate(reason: .actionPerformed)
                viewModel.replay()
            }
            PrimaryActionButton("plate.cta.confirm", action: viewModel.confirm)
                .disabled(!viewModel.canConfirm)
        }
    }

    private func action(_ way: PhotoProblem.WayOut) -> PermissionCard.Action {
        PermissionCard.Action(LocalizedStringKey(way.titleKey)) {
            switch way {
            case .tryAgain: viewModel.tryAgain()
            case .allow: viewModel.allowSending()
            case .list: showsList = true
            case .anotherPhoto: onCancel()
            case .close: onClose()
            }
        }
    }

    /// VoiceOver goes to the number, or first to the notice that it is only an example.
    private func focusResult() async {
        guard isResult else { return }
        try? await Task.sleep(for: .milliseconds(700))
        resultFocused = true
    }

    private var saveErrorIsShown: Binding<Bool> {
        Binding(
            get: { viewModel.saveError != nil },
            set: { isShown in if !isShown { viewModel.saveError = nil } }
        )
    }
}

/// What the person can do about a problem.
extension PhotoProblem {
    enum WayOut: String {
        case tryAgain
        case anotherPhoto
        case allow
        case list
        case close

        var titleKey: String { self == .tryAgain ? "action.tryAgain" : "photo.action.\(rawValue)" }
    }

    /// The list is only the emergency exit.
    var waysOut: (main: WayOut, other: WayOut) {
        switch self {
        case .offline, .slow, .down: (.tryAgain, .list)
        case .notFood, .unclear: (.anotherPhoto, .list)
        case .dayLimit: (.list, .close)
        case .notAllowed: (.allow, .list)
        }
    }

    var bodyKey: String { "photo.problem.\(rawValue).body" }

    var systemImage: String {
        switch self {
        case .offline: "wifi.slash"
        case .slow: "hourglass"
        case .down: "exclamationmark.triangle"
        case .notFood: "fork.knife"
        case .unclear: "camera.metering.unknown"
        case .dayLimit: "calendar"
        case .notAllowed: "hand.raised"
        }
    }
}
