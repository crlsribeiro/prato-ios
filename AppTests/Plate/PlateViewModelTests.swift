import Core
import Foundation
import Testing
@testable import Prato

/// Slice 1a scenarios of the PRD (Dado/Quando/Então), at view model level,
/// with fakes for the voice, the audio route and the storage.
@MainActor
@Suite("Plate view model · Scenarios")
struct PlateViewModelTests {
    private let rig = PlateTestRig()

    // MARK: Scenarios

    @Test(
        "Resultado com peso digitado: dado arroz, feijão e frango, quando digito 482, então vejo e ouço o número",
        .tags(.acceptance)
    )
    func resultWithTypedWeight() throws {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()

        // Quando
        let parsed = viewModel.submitWeight("482")

        // Então
        #expect(parsed == .valid(grams: 482))
        #expect(viewModel.phase == .result)
        #expect(viewModel.weighedGrams == 482)
        let result = try #require(viewModel.state.value)
        #expect(result.estimate.confidence == .weighed)
        #expect(result.summary.kcal == 590)
        #expect(result.summary.protein == 60)
        #expect(result.summary.carbs == 71)
        #expect(result.summary.fat == 5)
        #expect(viewModel.successCount == 1)
        #expect(rig.speaker.utterances == [
            .init(text: SpokenText.make(result.summary), language: SpokenText.language, policy: .respectSilentSwitch)
        ])
    }

    @Test(
        "Peso em quilos: dado alimentos escolhidos, quando digito 0,482, então o prato pesa 482 g",
        .tags(.acceptance)
    )
    func weightInKilos() {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()

        // Quando
        let parsed = viewModel.submitWeight("0,482")

        // Então
        #expect(parsed == .valid(grams: 482))
        #expect(viewModel.weighedGrams == 482)
        #expect(viewModel.state.value?.estimate.totalGrams == 482)
    }

    @Test(
        "Peso fora da faixa: dado alimentos escolhidos, quando digito 5000, então nada é calculado nem falado",
        .tags(.acceptance)
    )
    func weightOutOfRange() {
        // Dado
        let viewModel = rig.makeRiceBeansChicken()

        // Quando
        let parsed = viewModel.submitWeight("5000")

        // Então
        #expect(parsed == .outOfRange(grams: 5000))
        #expect(viewModel.weighedGrams == nil)
        #expect(viewModel.phase == .needsWeight)
        #expect(viewModel.state == .idle)
        #expect(viewModel.successCount == 0)
        #expect(rig.speaker.utterances.isEmpty)
        #expect(rig.speaker.announcements.isEmpty)
    }

    @Test(
        "Corrigir alimentos: dado um resultado, quando troco macarrão por batata, então recalcula e não fala de novo",
        .tags(.acceptance)
    )
    func correctFoods() throws {
        // Dado
        let viewModel = rig.makeViewModel()
        viewModel.toggle("rice")
        viewModel.toggle("pasta")
        viewModel.submitWeight("482")
        let before = try #require(viewModel.state.value)

        // Quando
        viewModel.toggle("pasta")
        viewModel.toggle("potato")

        // Então
        let after = try #require(viewModel.state.value)
        #expect(after.estimate.kcal < before.estimate.kcal)
        #expect(after.estimate.totalGrams == 482)
        #expect(rig.speaker.utterances.count == 1)
        #expect(viewModel.successCount == 1)
        #expect(viewModel.hasUnheardResult)

        // "Ouvir de novo" fala o resultado novo, mesmo no silencioso.
        viewModel.replay()
        #expect(rig.speaker.utterances.last == .init(
            text: after.spokenText,
            language: SpokenText.language,
            policy: .playEvenIfSilent
        ))
        #expect(viewModel.hasUnheardResult == false)
    }

    @Test(
        "Modo silencioso sem fone: quando o resultado aparece, a fala respeita o silencioso e há haptic de sucesso",
        .tags(.acceptance)
    )
    func silentModeWithoutHeadphones() {
        // Dado
        rig.audio.headphonesConnected = false
        let viewModel = rig.makeRiceBeansChicken()

        // Quando
        viewModel.submitWeight("482")

        // Então
        #expect(rig.speaker.utterances.map(\.policy) == [.respectSilentSwitch])
        #expect(viewModel.successCount == 1)
        #expect(viewModel.phase == .result)
        #expect(viewModel.lastSpeechAction == .speak(.respectSilentSwitch))
    }

    @Test(
        "VoiceOver ativo: quando o resultado aparece, ele é anunciado uma única vez, sem voz própria",
        .tags(.acceptance)
    )
    func voiceOverRunning() throws {
        // Dado
        rig.audio.voiceOverRunning = true
        let viewModel = rig.makeRiceBeansChicken()

        // Quando
        viewModel.submitWeight("482")
        viewModel.setPortion(.large, for: "rice")

        // Então
        let result = try #require(viewModel.state.value)
        #expect(rig.speaker.announcements.count == 1)
        #expect(rig.speaker.utterances.isEmpty)
        #expect(viewModel.successCount == 1)
        #expect(result.estimate.itemGrams["rice"] != nil)
    }
}
