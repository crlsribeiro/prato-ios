import Testing
@testable import Core

@Suite("DisplayName")
struct DisplayNameTests {
    @Test("Trims and joins spaces, tabs and line breaks (RN17)", arguments: [
        ("Ana", "Ana"),
        ("  Aninha ", "Aninha"),
        ("Ana   Maria", "Ana Maria"),
        ("Ana\n\tMaria", "Ana Maria"),
        ("Ana\r\nMaria", "Ana Maria"),
        ("Ana\u{A0}Maria", "Ana Maria")
    ])
    func cleansSpaces(raw: String, expected: String) {
        #expect(DisplayName(raw)?.value == expected)
    }

    @Test("Without anything to say there is no name", arguments: [
        nil, "", "   ", "\n\t", "\u{0}\u{7}", "\u{200B}", "\u{200D}"
    ])
    func emptyIsNil(raw: String?) {
        #expect(DisplayName(raw) == nil)
    }

    @Test("Control characters are removed")
    func removesControlCharacters() {
        #expect(DisplayName("A\u{0}n\u{7}a")?.value == "Ana")
    }

    @Test("At most 30 visible characters")
    func cutsAtLimit() {
        let exact = String(repeating: "a", count: 30)

        #expect(DisplayName(exact)?.value == exact)
        #expect(DisplayName(exact + "b")?.value == exact)
    }

    @Test("The cut never leaves a space at the end")
    func cutTrimsSpace() {
        let first = String(repeating: "a", count: 29)

        #expect(DisplayName(first + " Maria")?.value == first)
    }

    @Test("Emoji and accents count as one character and are never split")
    func keepsGraphemes() {
        let family = "\u{1F468}\u{200D}\u{1F469}\u{200D}\u{1F467}"

        #expect(DisplayName("Ana \(family)")?.value == "Ana \(family)")
        #expect(DisplayName(String(repeating: family, count: 31))?.value == String(repeating: family, count: 30))
        #expect(DisplayName("Jose\u{301}")?.value == "José")
    }

    @Test("A given name with two words is kept whole")
    func keepsCompoundName() {
        #expect(DisplayName("Ana Maria")?.value == "Ana Maria")
    }
}
