import Foundation

/// Name of a meal in Apple Health: "Arroz, feijão carioca, frango grelhado" (RN8).
public enum HealthFoodName {
    /// Joins the names with ", ", capital letter only on the first one, and cuts at `limit`
    /// characters with "…". Counting by `Character` keeps accents and emoji whole.
    /// - Parameter names: already localized by the app (String Catalog).
    public static func make(from names: [String], limit: Int = 80) -> String {
        let cleaned = names
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard let first = cleaned.first else { return "" }
        let parts = [capitalizingFirst(first)] + cleaned.dropFirst().map(lowercasingFirst)
        let joined = parts.joined(separator: ", ")
        guard joined.count > limit, limit > 1 else { return joined }
        var cut = String(joined.prefix(limit - 1))
        while let last = cut.last, last == "," || last == " " {
            cut.removeLast()
        }
        return cut + "…"
    }

    private static func capitalizingFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    private static func lowercasingFirst(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.lowercased() + text.dropFirst()
    }
}
