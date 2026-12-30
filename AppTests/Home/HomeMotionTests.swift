import Core
import SwiftUI
import Testing
import UIKit
@testable import Prato

/// SwiftUI also runs transitions outside of the main actor, where an isolated closure stops the app. Only drawing
/// the real screen shows it.
@MainActor
@Suite("Home · Motion")
struct HomeMotionTests {
    @Test("A meal grows on the ring and leaves it, without stopping the app", .tags(.regression))
    func arriveAndLeave() async throws {
        let day = TodayTestRig()
        let goal = try GoalTestRig()
        goal.clock.now = day.clock.now
        let book = goal.makeBook()
        try book.save(.answered(.ana))
        try day.repository.save(day.meal(at: day.date(day: 5, hour: 8), kcal: 320))
        let viewModel = day.makeViewModel()
        viewModel.load()
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        window.rootViewController = UIHostingController(rootView: HomeScreen(
            viewModel: viewModel,
            settings: SettingsInfo(catalogVersion: "test", goal: book),
            name: nil,
            links: HomeLinks {}
        ))
        window.makeKeyAndVisible()

        let lunch = day.meal(at: day.date(day: 5, hour: 12), kcal: 1500)
        try day.repository.save(lunch)
        viewModel.mealSaved(lunch)
        // The CI machine may take longer than the animation: wait for the arrival, not for a fixed time.
        for _ in 0 ..< 100 where viewModel.arrivedCount == 0 {
            try await Task.sleep(for: .milliseconds(100))
        }
        #expect(viewModel.arrivedCount == 1)

        viewModel.askToDelete(lunch)
        viewModel.confirmDelete()
        try await Task.sleep(for: .milliseconds(500))
        #expect(viewModel.state.value?.meals.count == 1)
    }
}
