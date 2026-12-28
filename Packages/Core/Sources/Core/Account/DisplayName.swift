/// How the app calls the person (RN4, RN17): from Apple or typed. An empty text is no name at all.
public struct DisplayName: Equatable, Sendable {
    public static let limit = 30

    public let value: String

    /// Joins spaces and line breaks, removes control characters and cuts at `limit` visible characters.
    public init?(_ raw: String?) {
        let words = (raw ?? "")
            .split(whereSeparator: \.isWhitespace)
            .map(Self.removingControls)
            .filter { !$0.isEmpty }
        let name = words.joined(separator: " ")
        // Invisible characters alone (zero width space) are not a name.
        guard name.unicodeScalars.contains(where: Self.isVisible) else { return nil }
        let cut = name.prefix(Self.limit)
        value = cut.last == " " ? String(cut.dropLast()) : String(cut)
    }

    private static func removingControls(_ word: Substring) -> String {
        var scalars = String.UnicodeScalarView()
        scalars.append(contentsOf: word.unicodeScalars.filter { $0.properties.generalCategory != .control })
        return String(scalars)
    }

    private static func isVisible(_ scalar: Unicode.Scalar) -> Bool {
        !scalar.properties.isWhitespace && scalar.properties.generalCategory != .format
    }
}
