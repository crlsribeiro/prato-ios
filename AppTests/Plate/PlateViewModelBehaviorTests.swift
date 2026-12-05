import Core
import Foundation
import Testing
@testable import Prato

/// Plate rules outside the Gherkin scenarios: phases, voice edge cases, errors, foods and saving.
@MainActor
@Suite("Plate view model · Behavior")
struct PlateViewModelBehaviorTests {
    private let rig = PlateTestRig()

    // MARK: Phases

    @Test("Without foods the plate is in phase A, with no number")
    func startsChoosing() {
        let viewModel = rig.makeViewModel()

        #expect(viewModel.phase == .choosing)
        #expect(viewModel.state == .idle)
        #expect(viewModel.gridFoods.map(\.id) == ["rice", "beans-carioca", "chicken-grilled", "pasta", "potato"])
    }

    @Test("With foods and no weight the plate is in phase B, still without a number")
    func needsWeight() {
        let viewModel = rig.makeRiceBeansChicken()

        #expect(viewModel.phase == .needsWeight)
        #expect(viewModel.state == .idle)
        #expect(rig.speaker.utterances.isEmpty)
    }

    @Test("Com fone, o resultado toca mesmo no silencioso")
    func headphonesPlayEvenIfSilent() {
        rig.audio.headphonesConnected = true
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(rig.speaker.utterances.map(\.policy) == [.playEvenIfSilent])
    }

    @Test("Com o ajuste Falar resultado desligado, não fala, mas há haptic e Ouvir de novo funciona")
    func speakSettingOff() {
        rig.speakSetting = false
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")
        #expect(rig.speaker.utterances.isEmpty)
        #expect(viewModel.successCount == 1)
        #expect(viewModel.lastSpeechAction == SpeechAction.none)

        viewModel.replay()
        #expect(rig.speaker.utterances.map(\.policy) == [.playEvenIfSilent])
    }

    @Test("Durante uma ligação o resultado não é falado")
    func inCall() {
        rig.audio.inCall = true
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight("482")

        #expect(rig.speaker.utterances.isEmpty)
    }

    @Test("Tocar em Ouvir de novo durante a fala para a voz")
    func replayWhileSpeakingStops() {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")
        rig.speaker.isSpeaking = true

        viewModel.replay()

        #expect(rig.speaker.stopCalls == 1)
        #expect(rig.speaker.utterances.count == 1)
    }

    @Test("Mudar o peso depois do resultado recalcula sem falar (RN11)")
    func changingWeightDoesNotSpeak() {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.submitWeight("600")

        #expect(viewModel.state.value?.estimate.totalGrams == 600)
        #expect(rig.speaker.utterances.count == 1)
        #expect(viewModel.hasUnheardResult)
    }

    @Test("Bastante dá mais gramas ao alimento e mantém o peso total")
    func portionChangesSplit() throws {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")
        let normal = try #require(viewModel.state.value?.estimate.itemGrams["rice"])

        viewModel.setPortion(.large, for: "rice")

        let large = try #require(viewModel.state.value?.estimate.itemGrams["rice"])
        #expect(large > normal)
        #expect(viewModel.portion(of: "rice") == .large)
        #expect(viewModel.state.value?.estimate.totalGrams == 482)
    }

    @Test("Removendo todos os chips no resultado, o prato volta para a fase A sem número")
    func removingAllFoodsGoesBackToChoosing() {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")

        #expect(viewModel.phase == .choosing)
        #expect(viewModel.state == .idle)
        #expect(viewModel.hasUnheardResult == false)
    }

    @Test("Peso vazio ou ilegível não muda nada", arguments: ["", "abc"])
    func emptyOrUnreadableWeight(text: String) {
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.submitWeight(text)

        #expect(viewModel.weighedGrams == nil)
        #expect(viewModel.state == .idle)
    }

    // MARK: Calculation error

    @Test("Alimento sem valor na tabela: erro de cálculo, chip marcado, nada falado; tirar o chip resolve")
    func unknownFood() throws {
        let viewModel = rig.makeViewModel(catalog: PlateTestCatalog.make(without: ["chicken-grilled"]))
        viewModel.toggle("rice")
        viewModel.toggle("beans-carioca")
        viewModel.toggle("chicken-grilled")

        viewModel.submitWeight("482")

        #expect(viewModel.state == .failed(.calculationFailed))
        #expect(viewModel.problemFood == "chicken-grilled")
        #expect(rig.speaker.utterances.isEmpty)

        viewModel.toggle("chicken-grilled")

        #expect(viewModel.problemFood == nil)
        #expect(viewModel.state.value != nil)
        #expect(rig.speaker.utterances.count == 1)
    }

    // MARK: Foods

    @Test("Um alimento do Adicionar entra no prato e aparece na grade depois dos 12 mais comuns")
    func addFromFullList() {
        let viewModel = rig.makeViewModel()

        viewModel.add("tomato")
        viewModel.add("tomato")

        #expect(viewModel.items == [PlateItem(foodID: "tomato")])
        #expect(viewModel.gridFoods.last?.id == "tomato")
        #expect(viewModel.isSelected("tomato"))
    }

    @Test("O Adicionar lista os alimentos de cada grupo")
    func foodsByGroup() {
        let viewModel = rig.makeViewModel()

        #expect(viewModel.foods(in: .salads).map(\.id) == ["tomato"])
        #expect(viewModel.foods(in: .base).map(\.id) == ["rice", "beans-carioca", "pasta"])
    }

    // MARK: Confirm

    @Test("Confirmar salva a refeição com a data da foto, miniatura, itens e versão da tabela")
    func confirmSaves() throws {
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.confirm()

        let meal = try #require(rig.repository.saved.first)
        #expect(meal.id == rig.mealID)
        #expect(meal.takenAt == rig.photo.takenAt)
        #expect(meal.thumbnailJPEG == rig.photo.thumbnailJPEG)
        #expect(meal.weighedGrams == 482)
        #expect(meal.confidence == .weighed)
        #expect(meal.catalogVersion == PlateTestCatalog.version)
        #expect(meal.items.map(\.foodID) == ["rice", "beans-carioca", "chicken-grilled"])
        #expect(viewModel.savedMeal == meal)
        #expect(rig.speaker.stopCalls == 1)
    }

    @Test("Sem resultado, Confirmar não salva nada (RN15)")
    func confirmNeedsResult() {
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.confirm()

        #expect(rig.repository.saved.isEmpty)
        #expect(viewModel.savedMeal == nil)
    }

    @Test("Falha ao salvar mostra o erro de armazenamento e mantém o resultado")
    func confirmFails() {
        rig.repository.failsToSave = true
        let viewModel = rig.makeRiceBeansChicken()
        viewModel.submitWeight("482")

        viewModel.confirm()

        #expect(viewModel.saveError == .storageFailed)
        #expect(viewModel.savedMeal == nil)
        #expect(viewModel.state.value != nil)
    }

    @Test("Cancelar para a voz")
    func cancelStopsSpeech() {
        let viewModel = rig.makeViewModel()

        viewModel.cancel()

        #expect(rig.speaker.stopCalls == 1)
    }
}
