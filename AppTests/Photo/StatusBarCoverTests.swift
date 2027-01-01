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
        let screen = try picture(of: host.view)
        #expect(try brightness(of: screen, atHeight: safeTop / 2) < 0.2)
        #expect(try brightness(of: screen, atHeight: safeTop - 2) < 0.2)
        #expect(try brightness(of: screen, atHeight: safeTop + 40) > 0.9)
    }

    /// One pixel per point.
    private func picture(of view: UIView) throws -> CGImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let image = UIGraphicsImageRenderer(size: view.bounds.size, format: format).image { _ in
            view.drawHierarchy(in: view.bounds, afterScreenUpdates: true)
        }
        return try #require(image.cgImage)
    }

    /// From 0 (black) to 1 (white), in the middle of the line.
    private func brightness(of image: CGImage, atHeight height: Double) throws -> Double {
        let line = CGRect(x: image.width / 2, y: Int(height), width: 1, height: 1)
        let point = try #require(image.cropping(to: line))
        var pixel = [UInt8](repeating: 0, count: 4)
        let context = try #require(CGContext(
            data: &pixel, width: 1, height: 1, bitsPerComponent: 8, bytesPerRow: 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ))
        context.draw(point, in: CGRect(x: 0, y: 0, width: 1, height: 1))
        return Double(pixel[1]) / 255
    }
}
