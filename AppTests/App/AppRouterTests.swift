import Core
import Foundation
import Testing
@testable import Prato

/// Camera → Plate → Today, as the design flow (02-design.md, "Fluxo principal").
@MainActor
@Suite("App router")
struct AppRouterTests {
    private let plate = PlateTestRig()
    private let day = TodayTestRig()

    private func makeRouter() -> AppRouter {
        let plate = plate
        return AppRouter(
            camera: CameraViewModel(camera: FakeCamera()),
            today: day.makeViewModel(),
            makePlate: { _ in plate.makeViewModel() }
        )
    }

    private var photo: PlatePhoto {
        PlatePhoto(thumbnailJPEG: nil, takenAt: day.clock.now)
    }

    @Test("The app opens on the camera, zero taps to the photo")
    func opensOnCamera() {
        let router = makeRouter()

        #expect(router.screen == .camera)
        #expect(router.plateViewModel == nil)
    }

    @Test("The Today pill shows today's total, or no number on an empty day")
    func pill() throws {
        let router = makeRouter()
        #expect(router.todayTotal == nil)

        try day.repository.save(day.meal(at: day.clock.now, kcal: 588))
        router.refreshPill()

        #expect(router.todayTotal == DayTotal(kcal: 590, isApproximate: false))

        try day.repository.save(day.meal(at: day.clock.now, confidence: .photo, kcal: 641.3))
        router.refreshPill()

        #expect(router.todayTotal == DayTotal(kcal: 1_230, isApproximate: true))
    }

    @Test("A photo opens the plate screen; cancel goes back to the camera")
    func photoThenCancel() {
        let router = makeRouter()

        router.photoTaken(photo)
        #expect(router.screen == .plate)
        #expect(router.plateViewModel != nil)

        router.plateCancelled()
        #expect(router.screen == .camera)
        #expect(router.plateViewModel == nil)
    }

    @Test(
        "Confirmar e salvar: confirmar no Prato abre Hoje com a refeição e o toast Desfazer",
        .tags(.acceptance)
    )
    func confirmOpensToday() throws {
        let router = makeRouter()
        router.photoTaken(photo)
        let viewModel = try #require(router.plateViewModel)
        viewModel.toggle("rice")
        viewModel.submitWeight("482")
        viewModel.confirm()
        let meal = try #require(viewModel.savedMeal)
        try day.repository.save(meal)

        router.mealSaved(meal)

        #expect(router.screen == .today)
        #expect(router.plateViewModel == nil)
        #expect(router.today.undo?.meal.id == meal.id)
    }

    @Test("The pill opens today; the camera button comes back with a fresh total")
    func todayAndBack() throws {
        let router = makeRouter()
        router.today.showPreviousDay()

        router.openToday()
        #expect(router.screen == .today)
        #expect(router.today.isToday)

        try day.repository.save(day.meal(at: day.clock.now, kcal: 640))
        router.openCamera()

        #expect(router.screen == .camera)
        #expect(router.todayTotal == DayTotal(kcal: 640, isApproximate: false))
    }
}
