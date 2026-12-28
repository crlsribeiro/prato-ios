import Core
import Foundation
import Observation

/// The plate screen: choose foods (phase A), give the weight or skip it (phase B), get the number (phase C).
/// Weight and skip actions live in `PlateViewModel+Weight.swift`.
@MainActor
@Observable
final class PlateViewModel {
    enum Phase: Equatable {
        /// A: no food yet.
        case choosing
        /// B: foods, no weight.
        case needsWeight
        /// C: foods and weight (or the weight skipped); the state holds the result or the calculation error.
        case result
    }

    struct Result: Equatable, Sendable {
        let estimate: PlateEstimate
        let summary: SpokenSummary
        /// Spoken and shown in the caption.
        let spokenText: String
    }

    let photo: PlatePhoto
    private(set) var items: [PlateItem] = []
    /// Set only through `submitWeight` (PlateViewModel+Weight.swift).
    var weighedGrams: Int?
    /// "Skip weight" was tapped (S2): phase C with a photo-only range. Forgotten when the plate is emptied.
    var skippedWeight = false
    private(set) var state: ViewState<Result> = .idle
    /// The food that broke the calculation (chip with a warning).
    private(set) var problemFood: FoodID?
    /// The numbers changed after the last time they were spoken (green dot on "Listen again").
    private(set) var hasUnheardResult = false
    /// What happened with the voice the last time a result was spoken (caption icon).
    private(set) var lastSpeechAction: SpeechAction = .none
    /// Bumped when a result appears; drives the success haptic.
    private(set) var successCount = 0
    private(set) var savedMeal: MealRecord?
    var saveError: AppError?
    /// 3c: order of the phase B actions, fixed when the plate opens.
    let weightPrompt: WeightPrompt
    /// 3c: "Deixei a estimativa na frente…", once per inversion.
    var showsHabitNote: Bool

    let environment: PlateEnvironment
    private let calculator: NutritionCalculator

    init(photo: PlatePhoto, environment: PlateEnvironment) {
        self.photo = photo
        self.environment = environment
        calculator = NutritionCalculator(catalog: environment.catalog)
        let habit = Self.habitStart(environment: environment)
        weightPrompt = habit.prompt
        showsHabitNote = habit.showsNote
    }

    var phase: Phase {
        if items.isEmpty { return .choosing }
        return (weighedGrams != nil || skippedWeight) ? .result : .needsWeight
    }

    var isSpeaking: Bool {
        environment.speech.isSpeaking
    }

    var spokenRange: Range<String.Index>? {
        environment.speech.spokenRange
    }

    // MARK: Foods

    /// The 12 quick picks, then any other chosen food (from "More") in the order it was added.
    var gridFoods: [Food] {
        let quickPicks = environment.catalog.quickPicks
        let extras = items
            .filter { item in !quickPicks.contains { $0.id == item.foodID } }
            .compactMap { environment.catalog.food($0.foodID) }
        return quickPicks + extras
    }

    func foods(in group: FoodGroup) -> [Food] {
        environment.catalog.foods.filter { $0.group == group }
    }

    func isSelected(_ id: FoodID) -> Bool {
        items.contains { $0.foodID == id }
    }

    func portion(of id: FoodID) -> Portion? {
        items.first { $0.foodID == id }?.portion
    }

    func toggle(_ id: FoodID) {
        if isSelected(id) {
            items.removeAll { $0.foodID == id }
        } else {
            items.append(PlateItem(foodID: id))
        }
        recalculate()
    }

    /// From the "Add food" sheet: adds the food if it is not on the plate yet.
    func add(_ id: FoodID) {
        guard !isSelected(id) else { return }
        toggle(id)
    }

    func setPortion(_ portion: Portion, for id: FoodID) {
        guard let index = items.firstIndex(where: { $0.foodID == id }), items[index].portion != portion else { return }
        items[index].portion = portion
        recalculate()
    }

    // MARK: Voice

    /// "Listen again": stops the voice if it is talking, otherwise says the current result.
    func replay() {
        if environment.speech.isSpeaking {
            environment.speech.stop()
            return
        }
        hasUnheardResult = false
        perform(speechAction(for: .replayTapped))
    }

    // MARK: Confirm and cancel

    /// Saves the meal (RN15). The day list and the undo toast come with task 1a-13.
    func confirm() {
        guard let estimate = state.value?.estimate else { return }
        environment.speech.stop()
        let meal = MealRecord(
            id: environment.makeID(),
            takenAt: photo.takenAt,
            items: items,
            estimate: estimate,
            catalogVersion: environment.catalog.version,
            thumbnailJPEG: photo.thumbnailJPEG
        )
        do {
            try environment.repository.save(meal)
            savedMeal = meal
        } catch {
            saveError = .storageFailed
        }
    }

    func cancel() {
        environment.speech.stop()
    }

    // MARK: Calculation

    /// Without a weight (skipped) the calculator returns the photo-only range (RN3).
    func recalculate() {
        if items.isEmpty { skippedWeight = false }
        guard !items.isEmpty, weighedGrams != nil || skippedWeight else {
            clearResult()
            return
        }
        let wasShowingResult = state.value != nil
        do throws(CalculationError) {
            let estimate = try calculator.estimate(items: items, weighedGrams: weighedGrams)
            let summary = SpokenSummary(estimate)
            state = .loaded(Result(estimate: estimate, summary: summary, spokenText: SpokenText.make(summary)))
            problemFood = nil
            if wasShowingResult {
                showRecalculatedResult()
            } else {
                showNewResult()
            }
        } catch {
            if case let .unknownFood(id) = error { problemFood = id }
            state = .failed(.calculationFailed)
            hasUnheardResult = false
        }
    }

    /// The "wow" moment: haptic and voice (or VoiceOver) as the number lands.
    private func showNewResult() {
        hasUnheardResult = false
        successCount += 1
        let action = speechAction(for: .resultAppeared)
        // Nothing spoken (setting off, call): no name, and the day is not used (login, RN6).
        if action != .none, let name = environment.takeNameForAutomaticSpeech() {
            addToSpokenText(name)
        }
        perform(action)
    }

    /// Voice, caption and "Listen again" read the same text, so they always match.
    private func addToSpokenText(_ name: String) {
        guard let result = state.value else { return }
        let text = SpokenText.make(result.summary, name: name)
        state = .loaded(Result(estimate: result.estimate, summary: result.summary, spokenText: text))
    }

    /// 3b: the range closed into a real weight. Success haptic only; the voice stays quiet (RN7).
    func ringClosed() {
        successCount += 1
    }

    /// RN11: edits never speak; old numbers stop and the dot invites to listen again.
    private func showRecalculatedResult() {
        if environment.speech.isSpeaking { environment.speech.stop() }
        hasUnheardResult = true
    }

    private func clearResult() {
        if environment.speech.isSpeaking { environment.speech.stop() }
        state = .idle
        problemFood = nil
        hasUnheardResult = false
    }

    private func speechAction(for trigger: SpeechTrigger) -> SpeechAction {
        let audio = environment.audioContext
        let context = SpeechContext(
            speakSetting: environment.speakSetting(),
            voiceOverRunning: audio.voiceOverRunning,
            headphonesConnected: audio.headphonesConnected,
            inCall: audio.inCall
        )
        return SpeechPolicy.action(for: trigger, in: context)
    }

    private func perform(_ action: SpeechAction) {
        guard let text = state.value?.spokenText else { return }
        lastSpeechAction = action
        switch action {
        case .none:
            break
        case .announceWithVoiceOver:
            environment.speech.announce(text)
        case let .speak(policy):
            environment.speech.speak(text, language: SpokenText.language, policy: policy)
        }
    }
}
