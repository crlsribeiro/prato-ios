import Foundation
import Testing
@testable import DesignSystem

/// One table of the design, with a goal of 1.650.
struct DayRingExample: Sendable {
    let kcal: [Int]
    let ends: [Double]
    /// Meals of each photo, and where it is.
    let photos: [(meals: [Int], angle: Double)]

    static let all = [
        Self(kcal: [320, 610, 140], ends: [69.8, 202.9, 233.5], photos: [([0], 69.8), ([1], 202.9), ([2], 233.5)]),
        Self(kcal: [320, 610, 10], ends: [69.8, 202.9, 205.1], photos: [([0], 69.8), ([1, 2], 205.1)]),
        Self(kcal: [90, 100, 610], ends: [19.6, 41.5, 174.5], photos: [([0, 1], 41.5), ([2], 174.5)]),
        Self(kcal: [10, 320, 1300], ends: [2.2, 72, 355.6], photos: [([0, 1], 72), ([2], 355.6)])
    ]
    static let sizes = [DayRingSize.standard(availableWidth: 390), .compact, .accessibility]
}

/// Where each meal goes in the ring of the day (RN22 and the tables of the design).
@Suite("Day ring · Layout")
struct DayRingLayoutTests {
    private func close(_ value: Double, _ expected: Double, _ margin: Double = 0.06) -> Bool {
        abs(value - expected) <= margin
    }

    // MARK: Sizes

    @Test("The three sizes of the design, with the smallest distance between two photos", arguments: [
        (DayRingSize.standard(availableWidth: 390), 296.0, 140.0, 19.0, 23.9),
        (.compact, 220, 104, 16, 26.7),
        (.accessibility, 160, 75, 11, 27.8)
    ])
    func sizes(size: DayRingSize, diameter: Double, radius: Double, overflow: Double, distance: Double) {
        #expect(size.diameter == diameter)
        #expect(size.radius == radius)
        #expect(size.overflow == overflow)
        #expect(close(size.minimumDistance, distance))
    }

    @Test("In a narrow iPhone the ring leaves 94 pt for the margins and the photos")
    func narrow() {
        #expect(DayRingSize.standard(availableWidth: 375).diameter == 281)
        #expect(DayRingSize.standard(availableWidth: 1000).diameter == 296)
        #expect(DayRingSize.standard(availableWidth: 0).diameter > 0)
    }

    // MARK: The tables of the design

    @Test("Cada prato no anel: os 4 exemplos, nos 3 tamanhos", arguments: DayRingExample.all, DayRingExample.sizes)
    func tables(example: DayRingExample, size: DayRingSize) {
        let layout = DayRingLayout(kcal: example.kcal, goal: 1650, size: size)

        #expect(zip(layout.ends, example.ends).allSatisfy { close($0, $1) })
        #expect(layout.photos.map(\.meals) == example.photos.map(\.meals))
        #expect(zip(layout.photos, example.photos).allSatisfy { close($0.angle, $1.angle) })
    }

    @Test("Durante o dia: 1.070 de 1.650 é 65% do anel; com mais 480, a quarta fica em 338,2°")
    func duringTheDay() {
        let layout = DayRingLayout(kcal: [320, 610, 140], goal: 1650, size: .compact)
        let more = DayRingLayout(kcal: [320, 610, 140, 480], goal: 1650, size: .compact)

        #expect(close(layout.progress, 0.65, 0.005))
        #expect(close(more.photos.last?.angle ?? 0, 338.2))
    }

    // MARK: Where a new photo lands

    @Test("The photo is at the end of its part, or in the place of its group", arguments: DayRingExample.sizes)
    func photoFrame(size: DayRingSize) throws {
        let ring = CGRect(x: 40, y: 100, width: size.diameter, height: size.diameter)
        // A quarter of the ring: on the right, in the middle.
        let one = DayRingLayout(kcal: [400], goal: 1600, size: size)
        let quarter = try #require(one.photoFrame(of: 0, in: ring, size: size))
        #expect(close(quarter.midX, ring.midX + size.radius))
        #expect(close(quarter.midY, ring.midY))
        #expect(close(quarter.width, size.photoDiameter))

        let group = DayRingLayout(kcal: [320, 610, 10], goal: 1650, size: size)
        #expect(group.photoFrame(of: 2, in: ring, size: size) != nil)
        // Under the newest one of the group, or not there.
        #expect(group.photoFrame(of: 1, in: ring, size: size) == nil)
        #expect(group.photoFrame(of: 7, in: ring, size: size) == nil)
    }

    @Test("Without a goal, the first photo is at the top")
    func photoFrameWithoutGoal() throws {
        let ring = CGRect(x: 0, y: 0, width: 220, height: 220)
        let layout = DayRingLayout(kcal: [0], goal: nil, size: .compact)
        let top = try #require(layout.photoFrame(of: 0, in: ring, size: .compact))

        #expect(close(top.midX, 110))
        #expect(close(top.midY, 6))
    }

    // MARK: Rules

    @Test("Above the goal the ring closes: the parts share the total, without a second turn")
    func aboveTheGoal() {
        let layout = DayRingLayout(kcal: [1000, 1000], goal: 1650, size: .compact)

        #expect(layout.ends == [180, 360])
        #expect(layout.progress == 1)
        #expect(layout.photos.map(\.angle) == [180, 360])
    }

    @Test("Empty is only the track")
    func empty() {
        for goal in [1650, nil] {
            let layout = DayRingLayout(kcal: [], goal: goal, size: .compact)
            #expect(layout.arcs.isEmpty)
            #expect(layout.photos.isEmpty)
            #expect(layout.progress == 0)
        }
    }

    @Test("A meal of 0 kcal has a photo and no part of the ring")
    func zero() {
        let layout = DayRingLayout(kcal: [500, 0, 600], goal: 1650, size: .compact)

        #expect(layout.arcs.map(\.meal) == [0, 2])
        #expect(layout.photos.flatMap(\.meals) == [0, 1, 2])
        #expect(DayRingLayout(kcal: [0], goal: 1650, size: .compact).photos.map(\.angle) == [0])
        #expect(DayRingLayout(kcal: [0], goal: 0, size: .compact).photos.map(\.angle) == [0])
    }

    @Test("Between two parts there are 3 pt, and a part smaller than that is not drawn")
    func gaps() throws {
        let size = DayRingSize.compact
        let layout = DayRingLayout(kcal: [500, 10, 500], goal: 3000, size: size)

        #expect(layout.arcs.map(\.meal) == [0, 2])
        let second = try #require(layout.arcs.last)
        let points = (second.start - layout.ends[1]) * .pi / 180 * size.radius
        #expect(close(points, 3, 0.001))
        #expect(second.end == layout.ends[2])
    }

    @Test("With two photos too close through the top, they become one")
    func twoAroundTheTop() {
        let layout = DayRingLayout(kcal: [10, 1640], goal: 1650, size: .compact)

        #expect(layout.photos.map(\.meals) == [[0, 1]])
        #expect(layout.photos.map(\.angle) == [360])
    }

    // MARK: Without a goal

    @Test("Sem meta: fotos distribuídas por igual, a primeira no topo, sem progresso", arguments: 1 ... 8)
    func withoutGoal(count: Int) {
        let layout = DayRingLayout(kcal: Array(repeating: 500, count: count), goal: nil, size: .compact)

        #expect(layout.arcs.isEmpty)
        #expect(layout.progress == 0)
        #expect(layout.photos.map(\.meals) == (0 ..< count).map { [$0] })
        #expect(layout.photos.map(\.angle) == (0 ..< count).map { Double($0) * 360 / Double(count) })
    }

    @Test("Without a goal, from the ninth on, the oldest share the photo at the top")
    func manyWithoutGoal() {
        let layout = DayRingLayout(kcal: Array(repeating: 100, count: 20), goal: nil, size: .compact)

        #expect(layout.photos.count == 8)
        #expect(layout.photos.first?.meals == Array(0 ... 12))
        #expect(layout.photos.first?.newest == 12)
        #expect(layout.photos.dropFirst().map(\.meals) == (13 ... 19).map { [$0] })
        #expect(layout.photos.last?.angle == 315)
    }

    // MARK: Any day

    /// The same days in every run.
    private struct Dice: RandomNumberGenerator {
        var state: UInt64
        mutating func next() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var value = state
            value = (value ^ (value >> 30)) &* 0xBF58_476D_1CE4_E5B9
            value = (value ^ (value >> 27)) &* 0x94D0_49BB_1331_11EB
            return value ^ (value >> 31)
        }
    }

    @Test(
        "20 mil dias sorteados por tamanho: nenhuma foto se sobrepõe e nenhuma refeição some",
        arguments: DayRingExample.sizes
    )
    func anyDay(size: DayRingSize) {
        var dice = Dice(state: 1650)
        var broken = 0
        for _ in 0 ..< 20_000 {
            let largest = [10, 200, 1500].randomElement(using: &dice) ?? 10
            let kcal = (0 ..< Int.random(in: 1 ... 30, using: &dice)).map { _ in
                Int.random(in: 0 ... largest / 10, using: &dice) * 10
            }
            let goal = Bool.random(using: &dice) ? Int.random(in: 16 ... 90, using: &dice) * 50 : nil
            if !isSound(DayRingLayout(kcal: kcal, goal: goal, size: size), kcal: kcal, goal: goal, size: size) {
                broken += 1
            }
        }
        #expect(broken == 0)
    }

    private func isSound(_ layout: DayRingLayout, kcal: [Int], goal: Int?, size: DayRingSize) -> Bool {
        let angles = layout.photos.map(\.angle)
        // On a circle, neighbors are enough, with the last one next to the first.
        let next = angles.dropFirst() + [(angles.first ?? 0) + 360]
        let apart = angles.count < 2 || zip(angles, next).allSatisfy { $1 - $0 >= size.minimumDistance - 1e-9 }
        let everyMealOnce = layout.photos.flatMap(\.meals) == Array(kcal.indices)
        let newestInPlace = goal == nil || angles.last == layout.ends.last
        let arcs = layout.arcs.allSatisfy { $0.start >= 0 && $0.end > $0.start && $0.end <= 360 + 1e-9 }
        let inOrder = zip(layout.arcs, layout.arcs.dropFirst()).allSatisfy { $0.end < $1.start }
        return apart && everyMealOnce && newestInPlace && arcs && inOrder && (0 ... 1).contains(layout.progress)
    }
}
