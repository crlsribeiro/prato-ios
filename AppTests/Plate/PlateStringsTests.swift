import Foundation
import Testing

/// Plate, weight and add-food texts in Portuguese are exactly the design microcopy.
@Suite("Plate strings")
struct PlateStringsTests {
    @Test("Plate texts match the design in Portuguese", arguments: [
        ("plate.title.choose", "O que tem no prato?"),
        ("plate.cta.chooseFirst", "Escolha o que tem no prato"),
        ("plate.cta.enterWeight", "Informar peso"),
        ("plate.cta.confirm", "Confirmar"),
        ("plate.hint.chooseFoods", "Escolha os alimentos e informe o peso para ver as calorias."),
        ("plate.hint.enterWeight", "Informe o peso da balança para um número mais certo."),
        ("plate.calcError.title", "Não consegui calcular este prato."),
        ("plate.calcError.body", "Tire o alimento marcado ou tente de novo."),
        ("plate.foods.title", "No prato"),
        ("plate.weight.label", "Peso"),
        ("speech.replay", "Ouvir de novo"),
        ("speech.stop", "Parar"),
        ("disclaimer.firstUse", "Os valores são estimativas para referência. O Prato não é um app médico."),
        ("disclaimer.ok", "Entendi"),
        ("weight.title", "Peso da balança"),
        ("weight.hint", "Digite em gramas (482) ou quilos (0,482)."),
        ("weight.tare", "Use o peso que aparece na balança, já sem o prato."),
        ("weight.outOfRange", "Confira o peso: o Prato aceita de 50 g a 2 kg."),
        ("weight.calculate", "Calcular"),
        ("addFood.title", "Adicionar ao prato"),
        ("plate.cta.skipWeight", "Pular peso"),
        ("plate.a11y.skipWeight.hint", "Mostra uma faixa estimada, sem peso."),
        ("plate.a11y.enterWeight.hint", "Abre o peso da balança."),
        ("plate.weight.add", "Adicionar peso"),
        ("plate.a11y.addWeight.hint", "Abre o peso da balança para um número mais certo."),
        ("plate.cta.seeEstimate", "Ver estimativa"),
        ("plate.hint.estimateFirst", "Sem balança, eu estimo pela porção de cada alimento."),
        ("plate.habit.note", "Deixei a estimativa na frente: você tem pulado o peso.")
    ])
    func portugueseText(key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }
}
