import Foundation
import Testing
@testable import DesignSystem

@Suite("Macro tile")
struct MacroTileTests {
    static let ptBR = Locale(identifier: "pt_BR")

    @Test(
        "Value shows grams, with a tilde when it is an estimate",
        arguments: [
            (38, false, "38\u{00A0}g"),
            (38, true, "~38\u{00A0}g"),
            (0, true, "~0\u{00A0}g"),
            (1_240, false, "1.240\u{00A0}g")
        ]
    )
    func formatsValue(grams: Int, approximate: Bool, expected: String) {
        #expect(MacroKind.valueText(grams: grams, isApproximate: approximate, locale: Self.ptBR) == expected)
    }

    @Test("Each macro has its own title key", arguments: [
        (MacroKind.protein, "macro.protein"),
        (.carbs, "macro.carbs"),
        (.fat, "macro.fat")
    ])
    func titleKey(kind: MacroKind, key: String) {
        #expect(kind.titleKey == key)
    }

    @Test("Tiles are listed in the order of the design: protein, carbs, fat")
    func order() {
        #expect(MacroKind.allCases == [.protein, .carbs, .fat])
    }
}
