import DesignSystem
import SwiftUI
import Testing
import UIKit
@testable import Prato

/// "Quanto de cada" on the simulator: a long food name stacked the options of its row only,
/// and "Bastante" was cut to "Basta…" in the others.
@MainActor
@Suite("Regression · Portion row")
struct PortionRowRegressionTests {
    /// iPhone of 375 pt minus the screen margins.
    private static let narrowRowWidth: CGFloat = 339

    @Test(
        "A long food name keeps the same row height as a short one",
        .tags(.regression),
        arguments: ["Frango grelhado", "Salada verde", "Carne bovina"]
    )
    func longNameKeepsOptionsSideBySide(name: String) {
        #expect(height(of: name) == height(of: "Ovo"))
    }

    private func height(of name: String) -> CGFloat {
        let row = PortionRow(
            name: Text(verbatim: name),
            selection: .constant(.normal),
            accessibilityLabel: Text(verbatim: name)
        )
        .environment(\.dynamicTypeSize, .large)
        let host = UIHostingController(rootView: row)
        return host.sizeThatFits(in: CGSize(width: Self.narrowRowWidth, height: 1000)).height
    }
}
