import Core
import Foundation
import Observation

/// Camera → Plate → Today (design "Fluxo principal"). The app opens on the camera; before it, only once,
/// the entry of the `login` flag (RN2).
@MainActor
@Observable
final class AppRouter {
    enum Screen: Equatable {
        case login
        case camera
        case plate
        case today
    }

    private(set) var screen: Screen
    /// The plate being built; only while on the plate screen.
    private(set) var plateViewModel: PlateViewModel?
    /// Today's total for the camera pill. `nil` on an empty day.
    private(set) var todayTotal: DayTotal?
    /// Zero, except right after the entry: the camera request waits for the transition.
    private(set) var cameraStartDelay: Duration = .zero

    let camera: CameraViewModel
    let today: TodayViewModel
    private let makePlate: (PlatePhoto) -> PlateViewModel

    /// `account` is `nil` with the `login` flag off: straight to the camera (RN16).
    init(
        camera: CameraViewModel,
        today: TodayViewModel,
        account: AccountSession? = nil,
        makePlate: @escaping (PlatePhoto) -> PlateViewModel
    ) {
        screen = account?.needsEntry == true ? .login : .camera
        self.camera = camera
        self.today = today
        self.makePlate = makePlate
        refreshPill()
    }

    /// Signed in, or continued without an account.
    func loginFinished() {
        guard screen == .login else { return }
        openCamera()
        cameraStartDelay = LoginTiming.cameraStartDelay
    }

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

    func refreshPill() {
        todayTotal = today.todayTotal()
    }
}
