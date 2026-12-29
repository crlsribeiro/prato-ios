import Core
import Foundation
import Observation

/// Camera → Plate → Today (design "Fluxo principal"). The app opens on the camera; before it, only once each,
/// the entry of the `login` flag (RN2) and the questionnaire of the `dailyGoal` flag (RN1).
@MainActor
@Observable
final class AppRouter {
    enum Screen: Equatable {
        case login
        case goal
        case camera
        case plate
        case today
    }

    private(set) var screen: Screen
    /// The answers being given; only while on the questionnaire.
    private(set) var questionnaire: QuestionnaireModel?
    /// Who already used the app reads that the meals are still there.
    private(set) var questionnaireMentionsMeals = false
    /// The plate being built; only while on the plate screen.
    private(set) var plateViewModel: PlateViewModel?
    /// Today's total for the camera pill. `nil` on an empty day.
    private(set) var todayTotal: DayTotal?
    /// Zero, except right after the entry or the questionnaire: the camera request waits for the transition.
    private(set) var cameraStartDelay: Duration = .zero

    let camera: CameraViewModel
    let today: TodayViewModel
    private let goal: GoalBook?
    private let goalCounters: GoalCounters?
    private var wasQuestionnaireSeen = false
    private let makePlate: (PlatePhoto) -> PlateViewModel

    /// `account` is `nil` with the `login` flag off (RN16), and `goal` with the `dailyGoal` flag off (RN40):
    /// without both, straight to the camera.
    init(
        camera: CameraViewModel,
        today: TodayViewModel,
        account: AccountSession? = nil,
        goal: GoalBook? = nil,
        goalCounters: GoalCounters? = nil,
        makePlate: @escaping (PlatePhoto) -> PlateViewModel
    ) {
        screen = account?.needsEntry == true ? .login : .camera
        self.camera = camera
        self.today = today
        self.goal = goal
        self.goalCounters = goalCounters
        self.makePlate = makePlate
        refreshPill()
        if screen != .login, goal?.needsQuestionnaire == true { openQuestionnaire() }
    }

    /// Signed in, or continued without an account.
    func loginFinished() {
        guard screen == .login else { return }
        if goal?.needsQuestionnaire == true {
            openQuestionnaire()
        } else {
            openCameraAfterTransition()
        }
    }

    // MARK: Questionnaire

    /// It is on screen (Diagnostics).
    func questionnaireShown() {
        guard questionnaire != nil, !wasQuestionnaireSeen else { return }
        wasQuestionnaireSeen = true
        goalCounters?.record(.seen)
    }

    /// Answered, skipped or left without saving.
    func questionnaireFinished() {
        guard questionnaire?.hasFinished == true else { return }
        countHowItEnded()
        questionnaire = nil
        openCameraAfterTransition()
    }

    private func openQuestionnaire() {
        guard let goal else { return }
        questionnaireMentionsMeals = today.hasMeals
        questionnaire = QuestionnaireModel(book: goal)
        screen = .goal
    }

    /// Only what was saved counts: otherwise the question comes back in the next launch.
    private func countHowItEnded() {
        guard case let .decided(record) = goal?.state else { return }
        goalCounters?.record(record.status == .skipped ? .skipped : .completed)
    }

    // MARK: Camera, plate and day

    func photoTaken(_ photo: PlatePhoto) {
        plateViewModel = makePlate(photo)
        screen = .plate
    }

    func plateCancelled() {
        plateViewModel = nil
        openCamera()
    }

    /// The meal "flies" to its day, with the undo toast.
    func mealSaved(_ meal: MealRecord) {
        today.mealSaved(meal)
        plateViewModel = nil
        screen = .today
    }

    /// From the pill: always today.
    func openToday() {
        today.showToday()
        screen = .today
    }

    func openCamera() {
        refreshPill()
        cameraStartDelay = .zero
        screen = .camera
    }

    private func openCameraAfterTransition() {
        openCamera()
        cameraStartDelay = LoginTiming.cameraStartDelay
    }

    func refreshPill() {
        todayTotal = today.todayTotal()
    }
}
