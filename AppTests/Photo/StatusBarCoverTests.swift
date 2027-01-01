import DesignSystem
import SwiftUI
import Testing
import UIKit
@testable import Prato

/// What scrolls up must disappear before the clock. Drawn for real, because it depends on the safe area.
@MainActor
@Suite("Photo · Status bar")
struct StatusBarCoverTests {
    private static let clockHeight = 80.0

    @Test("O conteúdo rolado some antes do relógio e continua visível abaixo dele", .tags(.regression))
    func coversOnlyTheStatusBar() async throws {
        let scene = try #require(UIApplication.shared.connectedScenes.first as? UIWindowScene)
        let window = UIWindow(windowScene: scene)
        defer { window.isHidden = true }
        let host = UIHostingController(rootView: ScrollView {
            Color.white.frame(height: 3000)
        }
        .defaultScrollAnchor(.center)
        .coversStatusBar())
        host.additionalSafeAreaInsets.top = Self.clockHeight
        window.rootViewController = host
        window.makeKeyAndVisible()
        try await Task.sleep(for: .milliseconds(500))

        let safeTop = host.view.safeAreaInsets.top
        #expect(try brightness(of: host.view, atHeight: safeTop / 2) < 0.2)
        #expect(try brightness(of: host.view, atHeight: safeTop - 2) < 0.2)
        #expect(try brightness(of: host.view, atHeight: safeTop + 40) > 0.9)
    }

    /// From 0 (black) to 1 (white), in the middle of the line.
    private func brightness(of view: UIView, atHeight height: Double) throws -> Double {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let point = CGRect(x: 0, y: 0, width: 1, height: 1)
        let image = UIGraphicsImageRenderer(bounds: point, format: format).image { _ in
            let origin = CGPoint(x: -view.bounds.midX, y: -height)
            view.drawHierarchy(in: CGRect(origin: origin, size: view.bounds.size), afterScreenUpdates: true)
        }
        let pixel = try #require(image.cgImage?.dataProvider?.data as Data?)
        return Double(pixel[1]) / 255
    }
}
