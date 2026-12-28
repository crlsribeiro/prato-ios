import Foundation
import Testing
@testable import DesignSystem
#if canImport(SwiftUI)
import SwiftUI
#endif

/// The ring and the cutlery of the app icon (login, PR 1i).
@Suite("Plate mark")
struct PlateMarkTests {
    @Test("The ring is open at 80%, with a stroke of 7.8% of the diameter", arguments: [44.0, 56, 148, 236])
    func iconProportions(diameter: Double) {
        #expect(PlateMarkGeometry.openProgress == 0.8)
        #expect(abs(PlateMarkGeometry.lineWidth(diameter: diameter) / diameter - 0.078) < 0.001)
    }

    @Test("At the size of the icon, the numbers are the ones of the icon")
    func iconSize() {
        #expect(PlateMarkGeometry.lineWidth(diameter: 772) == 60)
        #expect(PlateMarkGeometry.canvasSide(diameter: 772) == 1024)
    }

    @Test("Progress stays between empty and closed", arguments: [(-0.1, 0.0), (0, 0), (0.8, 0.8), (1, 1), (1.3, 1)])
    func progressIsClamped(progress: Double, expected: Double) {
        #expect(PlateMarkGeometry.clamped(progress) == expected)
    }

    #if canImport(SwiftUI)
    @Test("The cutlery fits inside the ring, almost centered")
    func cutleryFitsInsideTheRing() {
        let canvas = CGRect(x: 0, y: 0, width: 1024, height: 1024)
        let bounds = CutleryShape().path(in: canvas).boundingRect
        let innerRadius = 772.0 / 2 - 60
        let corner = hypot(max(512 - bounds.minX, bounds.maxX - 512), max(512 - bounds.minY, bounds.maxY - 512))

        #expect(corner < innerRadius)
        #expect(abs(bounds.midX - 512) < 1)
        #expect(abs(bounds.midY - 512) < 1)
    }

    @Test("The cutlery keeps its proportion in a rectangle")
    func cutleryIsNotStretched() {
        let square = CutleryShape().path(in: CGRect(x: 0, y: 0, width: 100, height: 100)).boundingRect
        let wide = CutleryShape().path(in: CGRect(x: 0, y: 0, width: 300, height: 100)).boundingRect

        #expect(abs(square.width - wide.width) < 0.01)
        #expect(abs(wide.midX - 150) < 0.2)
    }
    #endif
}
