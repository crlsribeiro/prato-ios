import CoreGraphics
import Testing
@testable import Prato

/// The notice cards ("Sua sessão foi encerrada.", "Mandei suas N refeições") touched the "Hoje" pill.
@Suite("Notice placement")
struct NoticePlacementTests {
    @Test(
        "The card keeps 12 pt from the Hoje pill, also when large text makes it taller",
        .tags(.regression),
        arguments: [(CGFloat(20), CGFloat(64)), (44, 64), (62, 82)]
    )
    func gap(lineHeight: CGFloat, top: CGFloat) {
        #expect(NoticePlacement.top(pillLineHeight: lineHeight) == top)
    }
}
