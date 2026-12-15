import Core
import Foundation
import Testing
@testable import Prato

/// Slice 3c scenario of the PRD (so-foto-sem-peso): the plate learns the habit of skipping the weight.
@MainActor
@Suite("Plate view model · Weight habit")
struct PlateWeightHabitTests {
    private let rig = PlateTestRig()

    init() {
        rig.skipWeightEnabled = true
    }

    @Test(
        "Hábito de pular o peso: depois de 3 só foto a estimativa vem na frente, e volta com uma pesada",
        .tags(.acceptance)
    )
    func habitInvertsAndComesBack() throws {
        // Dado
        try savePhotoStreak()

        // Quando
        let viewModel = rig.makeRiceBeansChicken()

        // Então
        #expect(viewModel.weightPrompt == .estimateFirst)
        #expect(viewModel.showsHabitNote)
        #expect(viewModel.canSkipWeight)

        // E, depois que eu confirmar uma refeição com peso, a ordem volta ao padrão, sem aviso
        try rig.saveMeal(.weighed, minutesAgo: 1)
        let next = rig.makeRiceBeansChicken()
        #expect(next.weightPrompt == .weightFirst)
        #expect(next.showsHabitNote == false)
    }

    @Test("A ordem invertida só vale na fase B: sem alimentos ou com resultado, nada de Ver estimativa")
    func estimateFirstOnlyInPhaseB() throws {
        try savePhotoStreak()
        let viewModel = rig.makeViewModel()
        #expect(viewModel.estimateGoesFirst == false)

        viewModel.toggle("rice")
        #expect(viewModel.estimateGoesFirst)

        viewModel.skipWeight()
        #expect(viewModel.estimateGoesFirst == false)
    }

    @Test("A nota aparece uma vez: some ao tocar num botão e não volta no prato seguinte")
    func noteOncePerInversion() throws {
        try savePhotoStreak()
        let viewModel = rig.makeRiceBeansChicken()
        #expect(viewModel.showsHabitNote)

        viewModel.habitNoteSeen()

        #expect(viewModel.showsHabitNote == false)
        let next = rig.makeRiceBeansChicken()
        #expect(next.weightPrompt == .estimateFirst)
        #expect(next.showsHabitNote == false)
    }

    @Test("Ver estimativa esconde a nota e mostra a faixa")
    func seeEstimateHidesNote() {
        try? savePhotoStreak()
        let viewModel = rig.makeRiceBeansChicken()

        viewModel.skipWeight()

        #expect(viewModel.showsHabitNote == false)
        #expect(viewModel.state.value?.estimate.confidence == .photo)
    }

    @Test("Uma nova inversão mostra a nota de novo")
    func newInversionShowsNoteAgain() throws {
        try savePhotoStreak()
        rig.makeRiceBeansChicken().habitNoteSeen()
        try rig.saveMeal(.weighed, minutesAgo: 2)
        _ = rig.makeRiceBeansChicken()

        try rig.saveMeal(.photo, minutesAgo: 1.5)
        try rig.saveMeal(.photo, minutesAgo: 1)
        try rig.saveMeal(.photo, minutesAgo: 0.5)
        let viewModel = rig.makeRiceBeansChicken()

        #expect(viewModel.weightPrompt == .estimateFirst)
        #expect(viewModel.showsHabitNote)
    }

    @Test("Só 2 refeições só foto: ordem padrão")
    func twoPhotoMealsKeepDefault() throws {
        try rig.saveMeal(.photo, minutesAgo: 20)
        try rig.saveMeal(.photo, minutesAgo: 10)

        #expect(rig.makeRiceBeansChicken().weightPrompt == .weightFirst)
    }

    @Test("Flag desligada: sempre peso primeiro, sem nota")
    func flagOff() throws {
        try savePhotoStreak()
        rig.skipWeightEnabled = false

        let viewModel = rig.makeRiceBeansChicken()

        #expect(viewModel.weightPrompt == .weightFirst)
        #expect(viewModel.showsHabitNote == false)
    }

    @Test("Se as refeições não carregam, a ordem padrão fica")
    func loadFailureKeepsDefault() throws {
        try savePhotoStreak()
        rig.repository.failsToLoad = true

        let viewModel = rig.makeRiceBeansChicken()

        #expect(viewModel.weightPrompt == .weightFirst)
        #expect(viewModel.showsHabitNote == false)
    }

    @Test("The note store remembers it was shown and forgets when the habit is undone")
    func noteStore() {
        let defaults = TestDefaults.make()
        let store = WeightHabitNoteStore(defaults: defaults)
        #expect(store.noteShown == false)

        store.noteShown = true
        #expect(WeightHabitNoteStore(defaults: defaults).noteShown)
        #expect(defaults.bool(forKey: "plate.habit.noteShown"))

        store.noteShown = false
        #expect(WeightHabitNoteStore(defaults: defaults).noteShown == false)
    }

    private func savePhotoStreak() throws {
        try rig.saveMeal(.photo, minutesAgo: 30)
        try rig.saveMeal(.photo, minutesAgo: 20)
        try rig.saveMeal(.photo, minutesAgo: 10)
    }
}
