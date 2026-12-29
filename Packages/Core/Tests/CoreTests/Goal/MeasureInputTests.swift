import Testing
@testable import Core

@Suite("MeasureInput (RN5)")
struct MeasureInputTests {
    // MARK: - Reading

    @Test("Age: whole years from 1 to 120", arguments: [
        ("1", 1), ("18", 18), ("120", 120), (" 30 ", 30),
        ("0", nil), ("121", nil), ("", nil), ("30,5", nil), ("-5", nil), ("abc", nil)
    ])
    func age(text: String, expected: Int?) {
        #expect(MeasureInput.age(text) == expected)
    }

    @Test("Height: centimeters, or meters below 3", arguments: [
        ("165", 165), ("1,65", 165), ("1.65", 165), ("1,7", 170), ("165,", 165),
        ("120", 120), ("230", 230), ("1,2", 120), ("2,3", 230),
        // Rounded to the centimeter, half up.
        ("1,654", 165), ("1,655", 166), ("165,4", 165), ("165,5", 166),
        ("119", nil), ("231", nil), ("1,19", nil), ("2,31", nil), ("2,99", nil),
        // 100 cm, 16 cm and 3 cm.
        ("1", nil), ("16", nil), ("3", nil),
        ("", nil), (",", nil), (",65", nil), ("1,6,5", nil), ("165 cm", nil), ("abc", nil)
    ])
    func height(text: String, expected: Int?) {
        #expect(MeasureInput.heightCm(text) == expected)
    }

    @Test("Weight: tenths of a kilo from 30 to 300 kg", .tags(.acceptance), arguments: [
        ("68", 680), ("68,1", 681), ("68.1", 681), ("68,", 680), ("30", 300), ("300", 3000), ("300,0", 3000),
        // Read digit by digit: with Double, 68.05 kg could become 680 tenths.
        ("68,05", 681), ("68,04", 680), ("68,96", 690),
        ("29,9", nil), ("300,1", nil), ("700", nil),
        ("", nil), ("1.068,5", nil), ("-68", nil), ("abc", nil),
        // Would overflow the arithmetic.
        ("99999999999999999999999", nil), ("922337203685477580,75", nil)
    ])
    func weight(text: String, expected: Int?) {
        #expect(MeasureInput.weightTenths(text) == expected)
    }

    // MARK: - Typing and pasting

    struct Edit: Sendable {
        let field: MeasureInput.Field
        let previous: String
        let new: String
        let kept: String
    }

    @Test("What is typed stays, up to what the field takes", arguments: [
        Edit(field: .age, previous: "3", new: "30", kept: "30"),
        Edit(field: .age, previous: "120", new: "1205", kept: "120"),
        Edit(field: .age, previous: "30", new: "30,", kept: "30"),
        Edit(field: .height, previous: "1", new: "1,", kept: "1,"),
        Edit(field: .height, previous: "1,6", new: "1,65", kept: "1,65"),
        Edit(field: .height, previous: "165", new: "1654", kept: "165"),
        Edit(field: .weight, previous: "68", new: "68.", kept: "68."),
        Edit(field: .weight, previous: "68,", new: "68,1", kept: "68,1"),
        Edit(field: .weight, previous: "68,0", new: "68,05", kept: "68,0"),
        Edit(field: .weight, previous: "300", new: "3000", kept: "300")
    ])
    func typing(edit: Edit) {
        #expect(MeasureInput.filtered(edit.new, previous: edit.previous, field: edit.field) == edit.kept)
    }

    @Test("Only one separator: another one is ignored", arguments: [
        Edit(field: .height, previous: "1,", new: "1,,", kept: "1,"),
        Edit(field: .height, previous: "1,65", new: "1,65.", kept: "1,65"),
        Edit(field: .weight, previous: "68,1", new: "6.8,1", kept: "68,1")
    ])
    func secondSeparator(edit: Edit) {
        #expect(MeasureInput.filtered(edit.new, previous: edit.previous, field: edit.field) == edit.kept)
    }

    @Test("Everything can be deleted", arguments: [
        Edit(field: .age, previous: "3", new: "", kept: ""),
        Edit(field: .weight, previous: "68,", new: "68", kept: "68"),
        // The first digit goes before the separator does.
        Edit(field: .height, previous: "1,65", new: ",65", kept: ",65")
    ])
    func deleting(edit: Edit) {
        #expect(MeasureInput.filtered(edit.new, previous: edit.previous, field: edit.field) == edit.kept)
    }

    @Test("Pasting a number works; pasting anything else changes nothing", arguments: [
        Edit(field: .weight, previous: "", new: " 68,1\n", kept: "68,1"),
        Edit(field: .weight, previous: "", new: "68,05", kept: "68,1"),
        Edit(field: .weight, previous: "", new: "68.96", kept: "69.0"),
        Edit(field: .weight, previous: "", new: "999,96", kept: ""),
        Edit(field: .weight, previous: "70", new: "1.068,5", kept: "70"),
        Edit(field: .weight, previous: "70", new: "68 kg", kept: "70"),
        Edit(field: .height, previous: "165", new: "hello", kept: "165"),
        Edit(field: .height, previous: "165", new: "  ", kept: "165"),
        Edit(field: .age, previous: "30", new: "-5", kept: "30"),
        Edit(field: .age, previous: "30", new: "٣٠", kept: "30")
    ])
    func pasting(edit: Edit) {
        #expect(MeasureInput.filtered(edit.new, previous: edit.previous, field: edit.field) == edit.kept)
    }
}
