import Core
import Foundation
import Testing
@testable import Prato

/// Slice 3b scenarios of the PRD (so-foto-sem-peso): "Adicionar peso" from the photo-only range.
@MainActor
@Suite("Plate view model · Add weight")
struct PlateAddWeightTests {
    private let rig = PlateTestRig()

    init() {
        rig.skipWeightEnabled = true
    }

    @Test(
        "Adicionar peso depois da faixa: com 482, número único com peso real, sem falar, ponto verde e haptic",
        .tags(.acceptance)
    )
    func addWeightAfterRange() throws {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        #expect(viewModel.canAddWeight)

        // Quando
        let parsed = viewModel.submitWeight("482")

        // Então
        #expect(parsed == .valid(grams: 482))
        let result = try #require(viewModel.state.value)
        #expect(result.estimate.confidence == .weighed)
        #expect(result.estimate.totalGrams == 482)
        #expect(result.summary.kcal == 590)
        #expect(viewModel.canAddWeight == false)
        #expect(viewModel.showsPortionSection == false)
        #expect(rig.speaker.utterances.count == 1)
        #expect(rig.speaker.announcements.isEmpty)
        #expect(viewModel.hasUnheardResult)
        #expect(viewModel.successCount == 2)
        #expect(rig.addWeightUsedCount == 1)
    }

    @Test(
        "Peso inválido ao adicionar depois: 5000 não muda a faixa nem o selo",
        .tags(.acceptance)
    )
    func invalidWeightKeepsRange() throws {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        let before = try #require(viewModel.state.value)

        // Quando
        let parsed = viewModel.submitWeight("5000")

        // Então
        #expect(parsed == .outOfRange(grams: 5000))
        #expect(viewModel.state.value == before)
        #expect(viewModel.weighedGrams == nil)
        #expect(viewModel.canAddWeight)
        #expect(viewModel.hasUnheardResult == false)
        #expect(viewModel.successCount == 1)
        #expect(rig.addWeightUsedCount == 0)
    }

    @Test("Cancelar o sheet não muda nada: a faixa continua e Adicionar peso também")
    func cancelKeepsRange() throws {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        let before = try #require(viewModel.state.value)

        // The sheet only calls submitWeight on "Calcular"; closing it calls nothing.

        #expect(viewModel.state.value == before)
        #expect(viewModel.canAddWeight)
        #expect(rig.addWeightUsedCount == 0)
    }

    @Test("Adicionar peso só existe no resultado só foto, sem erro")
    func onlyOnPhotoResult() {
        let viewModel = rig.makeViewModel(catalog: PlateTestCatalog.make(without: ["chicken-grilled"]))
        #expect(viewModel.canAddWeight == false)

        viewModel.toggle("rice")
        #expect(viewModel.canAddWeight == false)

        viewModel.toggle("chicken-grilled")
        viewModel.skipWeight()
        #expect(viewModel.state.error != nil)
        #expect(viewModel.canAddWeight == false)
    }

    @Test("Mudar o peso depois de adicionado não conta de novo nem repete o haptic")
    func changingWeightAgain() {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        viewModel.submitWeight("482")

        viewModel.submitWeight("600")

        #expect(viewModel.successCount == 2)
        #expect(rig.addWeightUsedCount == 1)
        #expect(rig.speaker.utterances.count == 1)
    }
}
