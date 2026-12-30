import Core
import Foundation
import Observation

/// When the text of the wait changes, and when it gives up.
struct PhotoTiming: Equatable {
    var searching = Duration.seconds(4)
    var slow = Duration.seconds(8)
    var limit = Duration.seconds(20)
}

/// What the photo screen depends on, besides what it shares with the plate screen (meals and voice).
@MainActor
struct PhotoPlateEnvironment {
    var sender: PhotoSender
    var table: FoodTable
    var language: FoodLanguage
    var plate: PlateEnvironment
    var timing = PhotoTiming()
}

/// The photo alone gives the calories: permission, wait, result with corrections, or one card with what went wrong.
@MainActor
@Observable
final class PhotoPlateViewModel {
    enum Wait: String {
        case looking
        case searching
        case slow
    }

    enum Phase: Equatable {
        case asking
        case waiting(Wait)
        case problem(PhotoProblem)
        case result
    }

    let photo: PlatePhoto
    private(set) var phase: Phase
    /// The answer is not about this photo: nothing is saved.
    private(set) var isExample = false
    private(set) var savedMeal: MealRecord?
    /// An example was confirmed: only leaves the screen.
    private(set) var exampleEnded = false
    var saveError: AppError?
    /// Bumped when a result appears; drives the success haptic.
    private(set) var successCount = 0
    /// The numbers changed after the last time they were spoken.
    private(set) var hasUnheardResult = false
    private(set) var lastSpeechAction: SpeechAction = .none

    let environment: PhotoPlateEnvironment
    private var plate = AnalyzedPlate()
    /// In doubt when the answer came: they stay on top, even after the person answers.
    private var doubts: Set<AnalyzedItem.ID> = []
    /// In the first automatic speech of the day.
    private var spokenName: String?
    private var hasStarted = false
    @ObservationIgnored private var sending: Task<Void, Never>?
    @ObservationIgnored private var clock: Task<Void, Never>?

    init(photo: PlatePhoto, environment: PhotoPlateEnvironment) {
        self.photo = photo
        self.environment = environment
        phase = environment.sender.consent.isAllowed ? .waiting(.looking) : .asking
    }

    // MARK: Permission and wait

    /// The screen appeared.
    func start() {
        guard !hasStarted else { return }
        hasStarted = true
        if phase != .asking { send() }
    }

    func allowSending() {
        environment.sender.consent.isAllowed = true
        send()
    }

    func refuseSending() {
        show(.notAllowed)
    }

    func tryAgain() {
        send()
    }

    /// Leaving the screen: an answer still on its way changes nothing.
    func cancel() {
        stopWaiting()
        speech.stop()
    }

    private func send() {
        stopWaiting()
        guard let upload = photo.upload else {
            show(.unclear)
            return
        }
        phase = .waiting(.looking)
        announce("photo.a11y.waiting")
        sending = Task { [weak self, sender = environment.sender] in
            let answer = await sender.send(upload)
            guard !Task.isCancelled else { return }
            self?.show(answer)
        }
        clock = Task { [weak self, timing = environment.timing] in
            try? await Task.sleep(for: timing.searching)
            self?.waited(.searching)
            try? await Task.sleep(for: timing.slow - timing.searching)
            self?.waited(.slow)
            try? await Task.sleep(for: timing.limit - timing.slow)
            guard !Task.isCancelled else { return }
            self?.show(.problem(.slow))
        }
    }

    private func waited(_ wait: Wait) {
        guard !Task.isCancelled else { return }
        phase = .waiting(wait)
        if wait == .slow { announce("photo.waiting.slow") }
    }

    private func stopWaiting() {
        sending?.cancel()
        clock?.cancel()
    }

    private func show(_ answer: PhotoAnswer) {
        stopWaiting()
        switch answer {
        case let .problem(problem):
            show(problem)
        case let .plate(plate, isExample):
            self.plate = plate
            self.isExample = isExample
            doubts = Set(plate.items.filter { $0.certainty == .low }.map(\.id))
            showResult()
        }
    }

    private func show(_ problem: PhotoProblem) {
        phase = .problem(problem)
        announce(problem.titleKey)
    }

    // MARK: Result and corrections

    /// What is on the plate, with the doubts first.
    var foods: [AnalyzedItem] {
        plate.includedItems.filter { doubts.contains($0.id) } + plate.includedItems.filter { !doubts.contains($0.id) }
    }

    var summary: SpokenSummary { SpokenSummary(plate.total) }

    func setPortion(_ portion: Portion, for id: AnalyzedItem.ID) {
        edit { $0.setPortion(portion, for: id) }
    }

    func chooseAlternative(at index: Int, for id: AnalyzedItem.ID) {
        edit { $0.chooseAlternative(at: index, for: id) }
    }

    func remove(_ id: AnalyzedItem.ID) {
        edit { $0.setIncluded(false, for: id) }
    }

    /// "Faltou algo" or, without an analysis, "Escolher da lista".
    func add(_ food: TableFood) {
        edit { $0.add(food, language: environment.language) }
        if phase != .result { showResult() }
    }

    /// Edits never speak; old numbers stop and the dot invites to listen again.
    private func edit(_ change: (inout AnalyzedPlate) -> Void) {
        let before = plate
        change(&plate)
        guard plate != before else { return }
        speech.stop()
        spokenName = nil
        hasUnheardResult = true
    }

    private func showResult() {
        phase = .result
        successCount += 1
        hasUnheardResult = false
        lastSpeechAction = isExample ? .none : environment.plate.speechAction(for: .resultAppeared)
        // With VoiceOver, the focus goes to the number and reads it.
        guard case .speak = lastSpeechAction else { return }
        spokenName = environment.plate.takeNameForAutomaticSpeech()
        environment.plate.say(spokenText, lastSpeechAction)
    }

    // MARK: Voice

    var isSpeaking: Bool { speech.isSpeaking }
    var spokenRange: Range<String.Index>? { speech.spokenRange }

    /// Spoken and shown in the caption.
    var spokenText: String {
        let text = SpokenText.analysis(summary, name: spokenName)
        return isExample ? Self.text("photo.example.title") + " " + text : text
    }

    /// "Listen again": stops the voice if it is talking.
    func replay() {
        guard !speech.isSpeaking else {
            speech.stop()
            return
        }
        hasUnheardResult = false
        lastSpeechAction = environment.plate.speechAction(for: .replayTapped)
        environment.plate.say(spokenText, lastSpeechAction)
    }

    private var speech: any SpeechSpeaking { environment.plate.speech }

    private func announce(_ key: String) {
        guard environment.plate.audioContext.voiceOverRunning else { return }
        speech.announce(Self.text(key))
    }

    private static func text(_ key: String) -> String {
        Bundle.main.localizedString(forKey: key, value: nil, table: nil)
    }

    // MARK: Confirm

    var canConfirm: Bool { phase == .result && !plate.includedItems.isEmpty }

    /// An example is never saved, so it never gets to the day or to Apple Health.
    func confirm() {
        guard canConfirm, savedMeal == nil else { return }
        speech.stop()
        guard !isExample else {
            exampleEnded = true
            return
        }
        let meal = MealRecord(
            id: environment.plate.makeID(),
            takenAt: photo.takenAt,
            plate: plate,
            tableVersion: environment.table.version,
            thumbnailJPEG: photo.thumbnailJPEG
        )
        do {
            try environment.plate.repository.save(meal)
            savedMeal = meal
        } catch {
            saveError = .storageFailed
        }
    }
}

extension PhotoProblem {
    var titleKey: String { "photo.problem.\(rawValue).title" }
}
