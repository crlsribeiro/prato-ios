import Core
import Foundation
import Observation

/// Camera → Plate → Today (design "Fluxo principal"). The app opens on the home (`home` flag) or on the camera;
/// before it, the entry of the `login` flag (RN2), again after signing out, and once the questionnaire of `dailyGoal` (RN1).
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
    /// The same, with the `photoAnalysis` flag: the photo alone gives the calories.
    private(set) var photoPlate: PhotoPlateViewModel?
    /// Today's total for the camera pill. `nil` on an empty day.
    private(set) var todayTotal: DayTotal?
    /// Zero, except right after the entry or the questionnaire: the camera request waits for the transition.
    private(set) var cameraStartDelay: Duration = .zero

    let camera: CameraViewModel
    let today: TodayViewModel
    let goal: GoalBook?
    private let account: AccountSession?
    private let goalCounters: GoalCounters?
    private let homeCounters: HomeCounters?
    private var wasQuestionnaireSeen = false
    private let makePlate: (PlatePhoto) -> PlateViewModel
    private let makePhotoPlate: ((PlatePhoto) -> PhotoPlateViewModel)?

    /// `account` is `nil` with the `login` flag off (RN16), and `goal` with the `dailyGoal` flag off (RN40):
    /// without both, straight to the first screen. `homeCounters` is `nil` with the `home` flag off, and
    /// `makePhotoPlate` with the `photoAnalysis` flag off.
    init(
        camera: CameraViewModel,
        today: TodayViewModel,
        account: AccountSession? = nil,
        goal: GoalBook? = nil,
        goalCounters: GoalCounters? = nil,
        homeCounters: HomeCounters? = nil,
        makePlate: @escaping (PlatePhoto) -> PlateViewModel,
        makePhotoPlate: ((PlatePhoto) -> PhotoPlateViewModel)? = nil
    ) {
        screen = account?.needsEntry == true ? .login : .camera
        self.account = account
        self.camera = camera
        self.today = today
        self.goal = goal
        self.goalCounters = goalCounters
        self.homeCounters = homeCounters
        self.makePlate = makePlate
        self.makePhotoPlate = makePhotoPlate
        refreshPill()
        guard screen != .login else { return }
        if goal?.needsQuestionnaire == true {
            openQuestionnaire()
        } else if showsHome {
            openToday()
        }
    }

    /// The `home` flag: the day is the home, and the app opens on it.
    var showsHome: Bool { homeCounters != nil }

    /// Signed out, or deleted the account: back to the entry, with nothing half done left behind.
    /// The camera stops when its screen leaves.
    func openEntryIfNeeded() {
        guard account?.isEntryDue == true, screen != .login else { return }
        forgetPlate()
        questionnaire = nil
        wasQuestionnaireSeen = false
        screen = .login
    }

    /// Signed in, or continued without an account.
    func loginFinished() {
        guard screen == .login else { return }
        if goal?.needsQuestionnaire == true {
            openQuestionnaire()
        } else {
            openFirstScreen()
        }
    }

    private func openFirstScreen() {
        if showsHome { openToday() } else { openCameraAfterTransition() }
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
        openFirstScreen()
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
        if let makePhotoPlate {
            photoPlate = makePhotoPlate(photo)
        } else {
            plateViewModel = makePlate(photo)
        }
        screen = .plate
    }

    func plateCancelled() {
        forgetPlate()
        openCamera()
    }

    /// Without a meal and without another photo: an example, or no more photos today.
    func plateClosed() {
        forgetPlate()
        openToday()
    }

    private func forgetPlate() {
        photoPlate?.cancel()
        photoPlate = nil
        plateViewModel = nil
    }

    /// The meal "flies" to its day, with the undo toast.
    func mealSaved(_ meal: MealRecord) {
        today.mealSaved(meal)
        forgetPlate()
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

    // MARK: Home

    /// It is on screen (Diagnostics).
    func homeShown() {
        homeCounters?.record(.opened)
    }

    func openCameraFromHome() {
        homeCounters?.record(.camera)
        openCamera()
    }

    /// At midnight, on return, and with another time zone or clock. The camera and a plate being built go on.
    func dayMayHaveChanged() {
        goal?.refresh()
        guard showsHome else { return }
        today.dayMayHaveChanged()
        refreshPill()
    }

    private func openCameraAfterTransition() {
        openCamera()
        cameraStartDelay = LoginTiming.cameraStartDelay
    }

    func refreshPill() {
        todayTotal = today.todayTotal()
    }
}
