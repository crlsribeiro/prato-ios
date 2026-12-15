import Core
import Foundation
import Testing
@testable import Prato

/// Slice 3a scenarios of the PRD (so-foto-sem-peso), at view model level.
/// Reference plate with the test catalog: rice 120 g + carioca beans 100 g + grilled chicken 100 g
/// = 388.6 kcal, range 272.0...505.2 (±30%), spoken as 270–510, centre 390.
@MainActor
@Suite("Plate view model · Skip weight")
struct PlateSkipWeightTests {
    private let rig = PlateTestRig()

    init() {
        rig.skipWeightEnabled = true
    }

    @Test(
        "Pular o peso: dado arroz, feijão e frango, quando toco em Pular peso, então vejo e ouço a faixa",
        .tags(.acceptance)
    )
    func skipWeightShowsRange() throws {
        // Dado
        rig.audio.headphonesConnected = true
        let viewModel = rig.makeRiceBeansChicken()
        #expect(viewModel.canSkipWeight)

        // Quando
        viewModel.skipWeight()

        // Então
        #expect(viewModel.phase == .result)
        #expect(viewModel.weighedGrams == nil)
        let result = try #require(viewModel.state.value)
        #expect(result.estimate.confidence == .photo)
        #expect(result.summary.kcalLow == 270)
        #expect(result.summary.kcalHigh == 510)
        #expect(result.summary.kcal == 390)
        #expect(result.summary.protein == 40)
        #expect(result.summary.carbs == 47)
        #expect(result.summary.fat == 3)
        #expect(result.estimate.kcalRange.lowerBound >= 0)
        #expect(viewModel.showsPortionSection)
        #expect(viewModel.canSkipWeight == false)
        #expect(viewModel.successCount == 1)
        #expect(rig.speaker.utterances == [
            .init(text: SpokenText.make(result.summary), language: SpokenText.language, policy: .playEvenIfSilent)
        ])
    }

    @Test("Pular o peso com VoiceOver: a faixa é anunciada uma única vez, sem voz própria", .tags(.acceptance))
    func skipWeightWithVoiceOver() throws {
        rig.audio.voiceOverRunning = true
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.skipWeight()

        let result = try #require(viewModel.state.value)
        #expect(rig.speaker.announcements == [result.spokenText])
        #expect(rig.speaker.utterances.isEmpty)
    }

    @Test(
        "Flag desligada: dado alimentos escolhidos, então não há Pular peso e só o peso calcula",
        .tags(.acceptance)
    )
    func flagOff() {
        // Dado
        rig.skipWeightEnabled = false
        let viewModel = rig.makeRiceBeansChicken()

        // Então
        #expect(viewModel.canSkipWeight == false)

        // Quando (mesmo que alguém chame)
        viewModel.skipWeight()

        #expect(viewModel.phase == .needsWeight)
        #expect(viewModel.state == .idle)
        #expect(rig.speaker.utterances.isEmpty)
    }

    @Test("Sem alimentos: não há Pular peso e nenhum número é calculado nem falado", .tags(.acceptance))
    func noFoods() {
        let viewModel = rig.makeViewModel()

        #expect(viewModel.canSkipWeight == false)
        viewModel.skipWeight()

        #expect(viewModel.phase == .choosing)
        #expect(viewModel.state == .idle)
        #expect(viewModel.successCount == 0)
        #expect(rig.speaker.utterances.isEmpty)
        #expect(rig.speaker.announcements.isEmpty)
    }

    @Test(
        "Mudar a porção recalcula a faixa: arroz em Bastante aumenta a faixa sem falar de novo",
        .tags(.acceptance)
    )
    func portionChangesRange() throws {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        let before = try #require(viewModel.state.value)

        // Quando
        viewModel.setPortion(.large, for: "rice")

        // Então
        let after = try #require(viewModel.state.value)
        #expect(after.summary.kcalLow == 330)
        #expect(after.summary.kcalHigh == 610)
        #expect(after.summary.kcalHigh > before.summary.kcalHigh)
        #expect(after.estimate.confidence == .photo)
        #expect(rig.speaker.utterances.count == 1)
        #expect(viewModel.successCount == 1)
        #expect(viewModel.hasUnheardResult)
    }

    @Test(
        "Remover todos os alimentos no resultado: volta à fase A e o pulo é esquecido",
        .tags(.acceptance)
    )
    func removingAllFoodsForgetsTheSkip() {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()

        // Quando
        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")

        // Então
        #expect(viewModel.phase == .choosing)
        #expect(viewModel.state == .idle)
        #expect(viewModel.showsPortionSection == false)

        // Escolher de novo cai na fase B.
        viewModel.toggle("rice")
        #expect(viewModel.phase == .needsWeight)
        #expect(viewModel.canSkipWeight)
        #expect(viewModel.state == .idle)
    }

    @Test(
        "Erro de cálculo: alimento sem valor na tabela fica marcado e nenhuma faixa é mostrada nem falada",
        .tags(.acceptance)
    )
    func calculationError() {
        // Dado
        let viewModel = rig.makeViewModel(catalog: PlateTestCatalog.make(without: ["chicken-grilled"]))
        viewModel.toggle("rice")
        viewModel.toggle("chicken-grilled")

        // Quando
        viewModel.skipWeight()

        // Então
        #expect(viewModel.phase == .result)
        #expect(viewModel.state == .failed(.calculationFailed))
        #expect(viewModel.problemFood == "chicken-grilled")
        #expect(viewModel.showsPortionSection == false)
        #expect(rig.speaker.utterances.isEmpty)
        #expect(viewModel.successCount == 0)

        // Tirar o chip marcado mostra a faixa como resultado novo (fala).
        viewModel.toggle("chicken-grilled")
        #expect(viewModel.state.value?.estimate.confidence == .photo)
        #expect(rig.speaker.utterances.count == 1)
    }

    @Test(
        "Flag desligada: a linha Peso aparece na fase B, como na 1a",
        .tags(.acceptance)
    )
    func weightRowWithFlagOff() {
        rig.skipWeightEnabled = false
        let viewModel = rig.makeViewModel()
        #expect(viewModel.showsWeightRow == false)

        viewModel.toggle("rice")
        #expect(viewModel.showsWeightRow)

        viewModel.submitWeight("482")
        #expect(viewModel.showsWeightRow)
    }

    @Test("Flag ligada: a linha Peso some na fase B e no resultado só foto, e volta com peso real")
    func weightRowWithFlagOn() {
        let viewModel = rig.makeRiceBeansChicken()
        #expect(viewModel.showsWeightRow == false)

        viewModel.skipWeight()
        #expect(viewModel.showsWeightRow == false)

        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")
        viewModel.toggle("rice")
        viewModel.submitWeight("482")
        #expect(viewModel.showsWeightRow)
    }

    @Test("Com peso real a seção Quanto de cada não aparece")
    func weighedResultHasNoPortionSection() {
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(viewModel.state.value?.estimate.confidence == .weighed)
        #expect(viewModel.showsPortionSection == false)
        #expect(viewModel.canSkipWeight == false)
    }

    @Test("Confirmar a faixa salva a refeição só foto sem peso")
    func confirmSavesPhotoMeal() throws {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.skipWeight()
        viewModel.setPortion(.large, for: "rice")

        viewModel.confirm()

        let meal = try #require(rig.repository.saved.first)
        #expect(meal.confidence == .photo)
        #expect(meal.weighedGrams == nil)
        #expect(meal.items.first { $0.foodID == "rice" }?.portion == .large)
        #expect(abs(meal.kcal - 465.4) < 0.001)
    }
}
