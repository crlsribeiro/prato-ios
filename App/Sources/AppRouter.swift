import Core
import Foundation
import Observation

/// Camera → Plate → Today (design "Fluxo principal"). The app opens on the camera.
@MainActor
@Observable
final class AppRouter {
    enum Screen: Equatable {
        case camera
        case plate
        case today
    }

    private(set) var screen: Screen = .camera
    /// The plate being built; only while on the plate screen.
    private(set) var plateViewModel: PlateViewModel?
    /// Today's total for the camera pill. `nil` on an empty day.
    private(set) var todayTotal: DayTotal?

    let camera: CameraViewModel
    let today: TodayViewModel
    private let makePlate: (PlatePhoto) -> PlateViewModel

    init(camera: CameraViewModel, today: TodayViewModel, makePlate: @escaping (PlatePhoto) -> PlateViewModel) {
        self.camera = camera
        self.today = today
        self.makePlate = makePlate
        refreshPill()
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
        screen = .camera
    }

    func refreshPill() {
        todayTotal = today.todayTotal()
    }
}
