import Core
import Testing
@testable import Prato

/// Typing, leaving a field and checking the measures, without a screen (design, "2b. Medidas").
@Suite("Goal · Measures form")
struct MeasuresFormTests {
    private func filled(
        age: String = "30", height: String = "165", weight: String = "68", sex: BiologicalSex? = .female
    ) -> MeasuresForm {
        var form = MeasuresForm()
        form.type(age, in: .age)
        form.type(height, in: .height)
        form.type(weight, in: .weight)
        if let sex { form.choose(sex) }
        return form
    }

    @Test("Filled in, it gives the measures in centimeters and tenths of a kilo")
    func complete() {
        var form = filled(height: "1,65", weight: "68,1")

        #expect(form.check() == nil)
        #expect(form.body == BodyMeasures(age: 30, heightCm: 165, weightTenths: 681, sex: .female))
        #expect(form.error == nil)
    }

    @Test("Meters become centimeters only when leaving the field", arguments: [
        ("1,65", "165"), ("1.65", "165"), ("1,7", "170"), ("165", "165"), ("1", "1"), ("16", "16")
    ])
    func meters(typed: String, shown: String) {
        var form = MeasuresForm()
        form.type(typed, in: .height)
        #expect(form.height == typed)

        form.leave(.height)

        #expect(form.height == shown)
    }

    @Test("A separator without decimals does not stay in the weight")
    func looseSeparator() {
        var form = MeasuresForm()
        form.type("68,", in: .weight)

        form.leave(.weight)

        #expect(form.weight == "68")
    }

    @Test("What is not a number changes nothing")
    func notNumbers() {
        var form = filled()

        form.type("30a", in: .age)
        form.type("3,0", in: .age)
        form.type("68,1,2", in: .weight)

        #expect(form.age == "30")
        #expect(form.weight == "68")
    }

    @Test("No error while typing; it shows when leaving, and goes away when the value is accepted")
    func invalidOnLeaving() {
        var form = MeasuresForm()
        form.type("700", in: .weight)
        #expect(form.error == nil)

        form.leave(.weight)
        #expect(form.error == .weight)
        #expect(form.isInvalid(.weight))
        #expect(form.warnings == 1)
        form.leave(.weight)
        #expect(form.warnings == 1, "The same mistake warns once")

        form.type("7", in: .weight)
        #expect(form.error == .weight)
        form.type("70", in: .weight)
        #expect(form.error == nil)
    }

    @Test("Leaving an empty field is not a mistake")
    func emptyOnLeaving() {
        var form = MeasuresForm()
        form.leave(.age)
        #expect(form.error == nil)
    }

    @Test("Medida inválida: vazio ou fora do limite não segue", .tags(.acceptance))
    func check() {
        var empty = MeasuresForm()
        #expect(empty.check() == .age)
        #expect(MeasuresForm.Field.allCases.allSatisfy(empty.isInvalid))

        var weight = filled(weight: "700")
        #expect(weight.check() == .weight)
        #expect(weight.body == nil)

        var noWeight = filled(weight: "")
        #expect(noWeight.check() == .weight)

        var noSex = filled(sex: nil)
        #expect(noSex.check() == .sex)
        noSex.choose(.undisclosed)
        #expect(noSex.error == nil)

        var several = filled(age: "0", height: "16")
        #expect(several.check() == .age)
        #expect(several.isInvalid(.height))
        #expect(!several.isInvalid(.weight))
        several.type("20", in: .age)
        #expect(several.error == .height, "The message goes to the next mistake")
    }

    @Test("Checking again with the same mistake warns again")
    func checkWarnsEachTime() {
        var form = MeasuresForm()
        _ = form.check()
        _ = form.check()
        #expect(form.warnings == 2)
    }

    // MARK: Under 18

    @Test("Menor de 18: ao sair da idade, os outros campos somem vazios", .tags(.acceptance), arguments: [
        ("17", true), ("1", true), ("18", false)
    ])
    func minor(age: String, isMinor: Bool) {
        var form = filled(age: "")
        form.type(age, in: .age)
        #expect(!form.isMinor, "The 1 of 18 cannot close the fields")

        form.leave(.age)

        #expect(form.isMinor == isMinor)
        #expect(form.height.isEmpty == isMinor)
        #expect(form.weight.isEmpty == isMinor)
        #expect((form.sex == nil) == isMinor)
        #expect(form.age == age)
    }

    @Test("Under 18 goes on with only the age, and never gives measures")
    func minorChecks() {
        var form = filled(age: "17", height: "", weight: "700", sex: nil)

        #expect(form.check() == nil)
        #expect(form.isMinor)
        #expect(form.body == nil)
        #expect(form.error == nil)
        #expect(form.weight.isEmpty)
    }

    @Test("Under 18, nothing enters the closed fields")
    func minorCannotType() {
        var form = MeasuresForm()
        form.type("17", in: .age)
        form.leave(.age)

        form.type("165", in: .height)
        form.type("68", in: .weight)
        form.choose(.male)

        #expect(form.height.isEmpty && form.weight.isEmpty && form.sex == nil)
    }

    @Test("Fixing the age brings the fields back, empty")
    func fixedAge() {
        var form = filled(age: "17")
        form.leave(.age)

        form.type("37", in: .age)
        #expect(form.isMinor, "Only when leaving the field")
        form.leave(.age)

        #expect(!form.isMinor)
        #expect(form.height.isEmpty && form.weight.isEmpty && form.sex == nil)
        #expect(form.error == nil)
    }

    @Test("Clearing the age after under 18 also opens the fields")
    func clearedAge() {
        var form = filled(age: "17")
        form.leave(.age)
        form.type("", in: .age)
        form.leave(.age)
        #expect(!form.isMinor)
    }

    // MARK: Order

    @Test("Next goes from age to height to weight, and stops")
    func order() {
        var form = MeasuresForm()
        #expect(form.field(after: .age) == .height)
        #expect(form.field(after: .height) == .weight)
        #expect(form.field(after: .weight) == nil)

        form.type("17", in: .age)
        form.leave(.age)
        #expect(form.field(after: .age) == nil)
    }

    // MARK: Answering again

    @Test("Filled in with what is kept", arguments: [(680, ",", "68"), (681, ",", "68,1"), (1005, ".", "100.5")])
    func prefilled(tenths: Int, separator: String, shown: String) {
        let body = BodyMeasures(age: 30, heightCm: 165, weightTenths: tenths, sex: .male)
        var form = MeasuresForm(body, decimalSeparator: separator)

        #expect(form.weight == shown)
        #expect(form.check() == nil)
        #expect(form.body == body)
    }
}
