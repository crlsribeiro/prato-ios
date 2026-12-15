// Prototype only: fake data for the "skip weight" slice (see 02-design.md). No real calculation.
import DesignSystem
import Foundation

/// Pouco / Normal / Bastante over the typical portion (D4): 0.5 / 1.0 / 1.5.
enum ProtoPortion: String, CaseIterable, Identifiable, Hashable {
    case small, normal, large

    var id: String { rawValue }

    var title: String {
        switch self {
        case .small: "Pouco"
        case .normal: "Normal"
        case .large: "Bastante"
        }
    }

    var factor: Double {
        switch self {
        case .small: 0.5
        case .normal: 1.0
        case .large: 1.5
        }
    }

    /// VoiceOver adjustable action: swipe up = more, swipe down = less.
    var more: ProtoPortion {
        switch self {
        case .small: .normal
        case .normal, .large: .large
        }
    }

    var less: ProtoPortion {
        switch self {
        case .large: .normal
        case .normal, .small: .small
        }
    }
}

/// A food with fake values for its typical portion.
struct ProtoSkipFood: Identifiable, Hashable {
    let id: String
    let name: String
    let typicalGrams: Double
    let kcal: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    /// Simulates a food with no value in the table (calculation error).
    var isBroken = false
}

/// The numbers of the result, already rounded like the app (RN9).
struct ProtoSkipResult: Equatable {
    let level: ConfidenceLevel
    let kcal: Int
    let low: Int
    let high: Int
    let protein: Int
    let carbs: Int
    let fat: Int

    var ringState: ConfidenceRingState {
        level == .photo ? .photo(low: low, high: high) : .weighed(kcal: kcal, marginPercent: 15)
    }

    var spokenText: String {
        switch level {
        case .photo:
            "Entre \(low) e \(high) calorias. Cerca de \(protein) gramas de proteína, "
                + "\(carbs) de carboidrato e \(fat) de gordura."
        case .weighed:
            "Cerca de \(kcal) calorias. \(protein) gramas de proteína, \(carbs) de carboidrato e \(fat) de gordura."
        }
    }
}

enum ProtoSkipData {
    /// Typical portions sum to 482 g and 640 kcal, so the examples match the PRD:
    /// photo 450–830 (center 640) and weighed 482 g → 640.
    static let rice = ProtoSkipFood(
        id: "rice", name: "Arroz", typicalGrams: 170, kcal: 210, protein: 4, carbs: 46, fat: 1
    )
    static let beans = ProtoSkipFood(
        id: "beans", name: "Feijão", typicalGrams: 150, kcal: 110, protein: 7, carbs: 20, fat: 1
    )
    static let chicken = ProtoSkipFood(
        id: "chicken", name: "Frango grelhado", typicalGrams: 162, kcal: 320, protein: 27, carbs: 6, fat: 19
    )

    static let grid: [ProtoSkipFood] = [
        rice, beans, chicken,
        .init(id: "beef", name: "Carne bovina", typicalGrams: 120, kcal: 260, protein: 30, carbs: 0, fat: 15),
        .init(id: "salad", name: "Salada verde", typicalGrams: 80, kcal: 15, protein: 1, carbs: 3, fat: 0),
        .init(id: "farofa", name: "Farofa", typicalGrams: 40, kcal: 160, protein: 1, carbs: 28, fat: 5),
        .init(id: "pasta", name: "Macarrão", typicalGrams: 150, kcal: 230, protein: 8, carbs: 45, fat: 2),
        .init(id: "potato", name: "Batata", typicalGrams: 120, kcal: 100, protein: 2, carbs: 22, fat: 0),
        .init(id: "egg", name: "Ovo", typicalGrams: 50, kcal: 75, protein: 6, carbs: 0, fat: 5),
        .init(id: "veggies", name: "Legumes", typicalGrams: 100, kcal: 40, protein: 2, carbs: 8, fat: 0),
        .init(id: "fish", name: "Peixe", typicalGrams: 120, kcal: 180, protein: 26, carbs: 0, fat: 8),
        .init(
            id: "mash", name: "Purê", typicalGrams: 120, kcal: 130, protein: 2, carbs: 18, fat: 5,
            isBroken: true
        )
    ]

    static let margin = 0.30

    /// Photo-only: typical portion × factor, ±30%, rounded to the ten (RN3).
    static func photoResult(_ plate: [ProtoSkipFood: ProtoPortion]) -> ProtoSkipResult {
        var kcal = 0.0, protein = 0.0, carbs = 0.0, fat = 0.0
        for (food, portion) in plate {
            kcal += food.kcal * portion.factor
            protein += food.protein * portion.factor
            carbs += food.carbs * portion.factor
            fat += food.fat * portion.factor
        }
        return ProtoSkipResult(
            level: .photo,
            kcal: tens(kcal),
            low: tens(max(0, kcal * (1 - margin))),
            high: tens(kcal * (1 + margin)),
            protein: Int(protein.rounded()),
            carbs: Int(carbs.rounded()),
            fat: Int(fat.rounded())
        )
    }

    /// With weight: the typical-portion total is scaled to the real weight.
    static func weighedResult(_ plate: [ProtoSkipFood: ProtoPortion], grams: Int) -> ProtoSkipResult {
        let typical = plate.reduce(0.0) { $0 + $1.key.typicalGrams * $1.value.factor }
        let photo = photoResult(plate)
        let scale = typical > 0 ? Double(grams) / typical : 0
        let center = plate.reduce(0.0) { $0 + $1.key.kcal * $1.value.factor } * scale
        return ProtoSkipResult(
            level: .weighed,
            kcal: tens(center),
            low: tens(center),
            high: tens(center),
            protein: Int((Double(photo.protein) * scale).rounded()),
            carbs: Int((Double(photo.carbs) * scale).rounded()),
            fat: Int((Double(photo.fat) * scale).rounded())
        )
    }

    static func tens(_ value: Double) -> Int {
        Int((value / 10).rounded()) * 10
    }
}

/// A meal in the day list prototype.
struct ProtoDayMeal: Identifiable {
    let id = UUID()
    let time: String
    let level: ConfidenceLevel
    let kcal: Int
    let low: Int
    let high: Int
    let protein: Int
    let carbs: Int
    let fat: Int

    static let lunchWeighed = ProtoDayMeal(
        time: "12:47", level: .weighed, kcal: 640, low: 640, high: 640, protein: 38, carbs: 72, fat: 21
    )
    static let dinnerPhoto = ProtoDayMeal(
        time: "20:15", level: .photo, kcal: 640, low: 450, high: 830, protein: 38, carbs: 72, fat: 21
    )
    static let snackPhoto = ProtoDayMeal(
        time: "16:02", level: .photo, kcal: 230, low: 160, high: 300, protein: 6, carbs: 30, fat: 9
    )
}
