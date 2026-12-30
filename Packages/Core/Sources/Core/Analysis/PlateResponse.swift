import Foundation

public extension PlateAnalysis {
    static let maximumItems = 12
    static let maximumAlternatives = 2

    /// Reads the answer of `POST /v1/plate`, version 1.
    ///
    /// New fields are ignored and unknown words become a doubt. An impossible item refuses the whole answer,
    /// because leaving it out would show fewer calories than the plate has. A bad alternative is just left out.
    static func decode(
        _ data: Data,
        table: FoodTable,
        language: FoodLanguage
    ) throws(PlateAnalysisError) -> PlateAnalysis {
        guard let response = try? JSONDecoder().decode(PlateResponse.self, from: data) else {
            throw .invalidResponse
        }
        switch response.status {
        case "not_food": return .notFood
        case "unclear": return .unclear
        case "ok": break
        default: throw .invalidResponse
        }
        let received = response.items ?? []
        let items = received.enumerated().compactMap { id, item in
            item.analyzed(id: id, table: table, language: language)
        }
        guard (1 ... maximumItems).contains(received.count), items.count == received.count else {
            throw .invalidResponse
        }
        return .plate(AnalyzedPlate(items: items))
    }
}

/// The JSON of the contract. Everything is optional: `analyzed` and `candidate` decide what is acceptable.
private struct PlateResponse: Decodable {
    let status: String
    let items: [Item]?

    struct Item: Decodable {
        let foodID: String?
        let name: String?
        let kind: String?
        let grams: Grams?
        let certainty: String?
        let per100g: NutrientsPer100g?
        let alternatives: [Item]?

        func analyzed(id: Int, table: FoodTable, language: FoodLanguage) -> AnalyzedItem? {
            let known = foodID.flatMap { table.food(FoodID(rawValue: $0)) }
            let kind = known?.kind ?? kind.flatMap(FoodKind.init) ?? .food
            guard let food = candidate(kind: kind, table: table, language: language) else { return nil }
            let others = (alternatives ?? []).compactMap { $0.candidate(kind: kind, table: table, language: language) }
            return AnalyzedItem(
                id: id,
                kind: kind,
                certainty: certainty.flatMap(Certainty.init) ?? .low,
                food: food,
                alternatives: Array(others.prefix(PlateAnalysis.maximumAlternatives))
            )
        }

        /// The table wins. Outside of it, the values must come with the food and be possible.
        private func candidate(kind: FoodKind, table: FoodTable, language: FoodLanguage) -> FoodCandidate? {
            guard let grams = grams.map({ GramsRange(low: $0.low, mid: $0.mid, high: $0.high) }), grams.isValid else {
                return nil
            }
            if let known = foodID.flatMap({ table.food(FoodID(rawValue: $0)) }) {
                return FoodCandidate(known, grams: grams, language: language)
            }
            let name = (name ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
            guard !name.isEmpty, let per100g, per100g.isPlausible(kind: kind) else { return nil }
            return FoodCandidate(foodID: nil, name: name, grams: grams, per100g: per100g, source: .estimated)
        }
    }

    struct Grams: Decodable {
        let low: Double
        let mid: Double
        let high: Double
    }
}

extension NutrientsPer100g {
    /// Up to 900 kcal (pure fat) and close to 4/4/9 kcal per gram of protein, carbs and fat.
    /// A drink may have more, because the contract does not say how much alcohol it has.
    func isPlausible(kind: FoodKind) -> Bool {
        guard (0 ... 900).contains(kcal), min(protein, carbs, fat) >= 0, protein + carbs + fat <= 105 else {
            return false
        }
        let fromMacros = 4 * protein + 4 * carbs + 9 * fat
        let tolerance = max(kcal * 0.25, 20)
        return fromMacros <= kcal + tolerance && (kind == .drink || kcal <= fromMacros + tolerance)
    }
}
