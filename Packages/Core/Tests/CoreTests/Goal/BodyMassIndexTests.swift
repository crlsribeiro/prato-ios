import Testing
@testable import Core

@Suite("BodyMassIndex (RN15)")
struct BodyMassIndexTests {
    struct Limit: Sendable {
        let age: Int
        let height: Int
        let weightTenths: Int
        let tenths: Int
        let category: BodyMassIndex.Category
    }

    @Test("Limits are exact, with 0.1 kg more and less", arguments: [
        Limit(age: 30, height: 200, weightTenths: 739, tenths: 184, category: .low),
        Limit(age: 30, height: 200, weightTenths: 740, tenths: 185, category: .adequate),
        Limit(age: 30, height: 200, weightTenths: 741, tenths: 185, category: .adequate),
        Limit(age: 30, height: 160, weightTenths: 511, tenths: 199, category: .adequate),
        Limit(age: 30, height: 160, weightTenths: 512, tenths: 200, category: .adequate),
        Limit(age: 30, height: 160, weightTenths: 513, tenths: 200, category: .adequate),
        Limit(age: 30, height: 160, weightTenths: 639, tenths: 249, category: .adequate),
        Limit(age: 30, height: 160, weightTenths: 640, tenths: 250, category: .overweight),
        Limit(age: 30, height: 160, weightTenths: 641, tenths: 250, category: .overweight),
        Limit(age: 30, height: 160, weightTenths: 767, tenths: 299, category: .overweight),
        Limit(age: 30, height: 160, weightTenths: 768, tenths: 300, category: .obesity),
        Limit(age: 30, height: 170, weightTenths: 1155, tenths: 399, category: .obesity),
        Limit(age: 30, height: 170, weightTenths: 1156, tenths: 400, category: .obesity),
        Limit(age: 30, height: 170, weightTenths: 1157, tenths: 400, category: .obesity)
    ])
    func adultLimits(limit: Limit) {
        let index = bodyMassIndex(of: limit)

        #expect(index.tenths == limit.tenths)
        #expect(index.category == limit.category)
        #expect(index.scale == .adult)
    }

    @Test("From 60, 22 and 27 are adequate and there is no obesity range", .tags(.acceptance), arguments: [
        Limit(age: 65, height: 200, weightTenths: 879, tenths: 219, category: .low),
        Limit(age: 65, height: 200, weightTenths: 880, tenths: 220, category: .adequate),
        Limit(age: 65, height: 200, weightTenths: 1080, tenths: 270, category: .adequate),
        Limit(age: 65, height: 200, weightTenths: 1081, tenths: 270, category: .overweight),
        Limit(age: 65, height: 160, weightTenths: 700, tenths: 273, category: .overweight),
        Limit(age: 65, height: 170, weightTenths: 1156, tenths: 400, category: .overweight)
    ])
    func sixtyPlusLimits(limit: Limit) {
        let index = bodyMassIndex(of: limit)

        #expect(index.tenths == limit.tenths)
        #expect(index.category == limit.category)
        #expect(index.scale == .sixtyPlus)
    }

    @Test("The limits of the scale are where the classification changes", arguments: [30, 65])
    func scaleLimits(age: Int) {
        // With 200 cm, each tenth of the index is 0.4 kg.
        func index(_ tenths: Int, more extra: Int = 0) -> BodyMassIndex {
            BodyMassIndex(body: BodyMeasures(age: age, heightCm: 200, weightTenths: tenths * 4 + extra, sex: .male))
        }
        let limits = index(200).scale.limits

        #expect(limits == (age == 30 ? [185, 250, 300] : [220, 270]))
        for limit in limits {
            #expect(index(limit, more: -1).category != index(limit, more: 1).category)
        }
    }

    @Test("The same body changes scale at 60")
    func scaleChangesAtSixty() {
        let at59 = BodyMassIndex(body: BodyMeasures(age: 59, heightCm: 160, weightTenths: 560, sex: .female))
        let at60 = BodyMassIndex(body: BodyMeasures(age: 60, heightCm: 160, weightTenths: 560, sex: .female))

        #expect(at59.scale == .adult)
        #expect(at59.category == .adequate)
        #expect(at60.scale == .sixtyPlus)
        #expect(at60.category == .low)
        #expect(at59.tenths == at60.tenths)
    }

    @Test("Every accepted height and weight shows a truncated tenth that agrees with the range")
    func everyAcceptedBody() {
        var mistakes: [String] = []
        for height in 120 ... 230 {
            for weight in 300 ... 3000 {
                let index = BodyMassIndex(
                    body: BodyMeasures(age: 30, heightCm: height, weightTenths: weight, sex: .female)
                )
                let square = height * height
                let isTruncated = index.tenths * square <= 10000 * weight
                    && 10000 * weight < (index.tenths + 1) * square
                if !isTruncated || index.category != category(ofTenths: index.tenths) {
                    mistakes.append("\(height) cm, \(weight) tenths of a kilo")
                }
            }
        }

        #expect(mistakes.isEmpty, "\(mistakes.prefix(5))")
    }

    private func bodyMassIndex(of limit: Limit) -> BodyMassIndex {
        BodyMassIndex(body: BodyMeasures(
            age: limit.age, heightCm: limit.height, weightTenths: limit.weightTenths, sex: .female
        ))
    }

    /// The adult limits have one decimal, so the truncated value falls in the same range as the exact one.
    private func category(ofTenths tenths: Int) -> BodyMassIndex.Category {
        switch tenths {
        case ..<185: .low
        case ..<250: .adequate
        case ..<300: .overweight
        default: .obesity
        }
    }
}
