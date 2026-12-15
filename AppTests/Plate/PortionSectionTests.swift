import Core
import DesignSystem
import Foundation
import Testing
@testable import Prato

/// "Quanto de cada" (slice 3a, design decision 3): the portion mapping, the order of the rows and the texts.
@MainActor
@Suite("Plate · Portion section")
struct PortionSectionTests {
    private let rig = PlateTestRig()

    @Test("Portion and the design system option map both ways", arguments: [
        (Portion.small, PortionOption.small),
        (.normal, .normal),
        (.large, .large)
    ])
    func mapping(portion: Portion, option: PortionOption) {
        #expect(portion.option == option)
        #expect(Portion(option) == portion)
    }

    @Test("Rows follow the order the chips were chosen")
    func rowsFollowItems() {
        rig.skipWeightEnabled = true
        let viewModel = rig.makeViewModel()
        viewModel.toggle("chicken-grilled")
        viewModel.toggle("rice")
        viewModel.skipWeight()

        #expect(viewModel.portionFoods.map(\.id) == ["chicken-grilled", "rice"])
    }

    @Test("The middle of the range reads like the design in Portuguese")
    func rangeCenterText() throws {
        let bundle = try portugueseBundle()
        let format = bundle.localizedString(forKey: "plate.rangeCenter %lld", value: nil, table: "Localizable")

        #expect(String(format: format, 640) == "~640 no centro da faixa")
    }

    @Test("Portion texts match the design in Portuguese", arguments: [
        ("plate.portions.title", "Quanto de cada"),
        ("plate.portion.a11y.label %@", "Porção de %@"),
        (
            "plate.portion.tip",
            "Sem balança, eu uso a porção típica de cada alimento. Ajuste aqui se tiver mais ou menos."
        )
    ])
    func portugueseText(key: String, expected: String) throws {
        let bundle = try portugueseBundle()

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }

    private func portugueseBundle() throws -> Bundle {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        return try #require(Bundle(path: path))
    }
}
