// Prototype only: fake data for the plate photo and spoken weight flow.
// Not part of any target. Copy pieces into the app when the real feature is built.
import Foundation

enum ProtoConfidence: Equatable {
    case photo
    case weighed
}

struct ProtoFood: Identifiable, Hashable {
    let id: String
    let name: String
    /// Fake kcal per 100 g.
    let kcalPer100g: Double
    let proteinPer100g: Double
    let carbsPer100g: Double
    let fatPer100g: Double
    /// Typical share of a plate when there is no photo proportion.
    let typicalShare: Double
}

struct ProtoResult: Equatable {
    let kcal: Int
    let kcalLow: Int
    let kcalHigh: Int
    let protein: Int
    let carbs: Int
    let fat: Int
    let confidence: ProtoConfidence

    var spokenText: String {
        switch confidence {
        case .weighed:
            "Cerca de \(kcal) calorias. \(protein) gramas de proteína, \(carbs) de carboidrato e \(fat) de gordura."
        case .photo:
            "Entre \(kcalLow) e \(kcalHigh) calorias. Cerca de \(protein) gramas de proteína, "
                + "\(carbs) de carboidrato e \(fat) de gordura."
        }
    }
}

struct ProtoMeal: Identifiable {
    let id = UUID()
    let time: String
    let result: ProtoResult
}

enum ProtoData {
    static let foods: [ProtoFood] = [
        ProtoFood(id: "rice", name: "Arroz", kcalPer100g: 128, proteinPer100g: 2.5,
                  carbsPer100g: 28, fatPer100g: 0.2, typicalShare: 0.30),
        ProtoFood(id: "beans", name: "Feijão", kcalPer100g: 76, proteinPer100g: 4.8,
                  carbsPer100g: 13.6, fatPer100g: 0.5, typicalShare: 0.20),
        ProtoFood(id: "chicken", name: "Frango grelhado", kcalPer100g: 159, proteinPer100g: 32,
                  carbsPer100g: 0, fatPer100g: 2.5, typicalShare: 0.25),
        ProtoFood(id: "beef", name: "Carne bovina", kcalPer100g: 219, proteinPer100g: 27,
                  carbsPer100g: 0, fatPer100g: 12, typicalShare: 0.25),
        ProtoFood(id: "salad", name: "Salada verde", kcalPer100g: 15, proteinPer100g: 1.2,
                  carbsPer100g: 2.5, fatPer100g: 0.2, typicalShare: 0.10),
        ProtoFood(id: "farofa", name: "Farofa", kcalPer100g: 406, proteinPer100g: 2.1,
                  carbsPer100g: 80, fatPer100g: 9, typicalShare: 0.05),
        ProtoFood(id: "pasta", name: "Macarrão", kcalPer100g: 102, proteinPer100g: 3.4,
                  carbsPer100g: 19.9, fatPer100g: 1.2, typicalShare: 0.20),
        ProtoFood(id: "potato", name: "Batata", kcalPer100g: 87, proteinPer100g: 1.9,
                  carbsPer100g: 20, fatPer100g: 0.1, typicalShare: 0.15),
        ProtoFood(id: "egg", name: "Ovo", kcalPer100g: 146, proteinPer100g: 13,
                  carbsPer100g: 0.6, fatPer100g: 9.5, typicalShare: 0.10),
        ProtoFood(id: "veggies", name: "Legumes", kcalPer100g: 35, proteinPer100g: 1.5,
                  carbsPer100g: 7, fatPer100g: 0.2, typicalShare: 0.10),
        ProtoFood(id: "fish", name: "Peixe", kcalPer100g: 140, proteinPer100g: 26,
                  carbsPer100g: 0, fatPer100g: 3.5, typicalShare: 0.20),
        ProtoFood(id: "mash", name: "Purê", kcalPer100g: 110, proteinPer100g: 2,
                  carbsPer100g: 15, fatPer100g: 4.5, typicalShare: 0.15)
    ]

    /// Fake calculation: splits the weight by typical share, like the proposed 1a rule.
    static func result(for foods: Set<ProtoFood>, grams: Int?) -> ProtoResult? {
        guard !foods.isEmpty else { return nil }
        let totalShare = foods.reduce(0) { $0 + $1.typicalShare }
        let plateGrams = Double(grams ?? 450)
        var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0
        for food in foods {
            let foodGrams = plateGrams * food.typicalShare / totalShare
            kcal += food.kcalPer100g * foodGrams / 100
            protein += food.proteinPer100g * foodGrams / 100
            carbs += food.carbsPer100g * foodGrams / 100
            fat += food.fatPer100g * foodGrams / 100
        }
        let rounded = Int((kcal / 10).rounded()) * 10
        return ProtoResult(
            kcal: rounded,
            kcalLow: Int((kcal * 0.7 / 10).rounded()) * 10,
            kcalHigh: Int((kcal * 1.3 / 10).rounded()) * 10,
            protein: Int(protein.rounded()),
            carbs: Int(carbs.rounded()),
            fat: Int(fat.rounded()),
            confidence: grams == nil ? .photo : .weighed
        )
    }

    /// RN6: below 10 is kilograms, otherwise grams. Returns nil when it cannot be parsed.
    static func grams(from text: String) -> Int? {
        let normalized = text.replacingOccurrences(of: ",", with: ".")
        guard let value = Double(normalized), value > 0 else { return nil }
        return value < 10 ? Int((value * 1000).rounded()) : Int(value.rounded())
    }

    static let validRange = 50...2000

    static let sampleMeals: [ProtoMeal] = [
        ProtoMeal(time: "12:47", result: ProtoResult(kcal: 640, kcalLow: 450, kcalHigh: 830,
                                                     protein: 38, carbs: 72, fat: 21, confidence: .weighed)),
        ProtoMeal(time: "08:10", result: ProtoResult(kcal: 380, kcalLow: 270, kcalHigh: 490,
                                                     protein: 14, carbs: 52, fat: 12, confidence: .photo))
    ]
}
