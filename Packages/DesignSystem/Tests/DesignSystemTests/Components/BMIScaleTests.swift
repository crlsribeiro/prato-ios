import Testing
@testable import DesignSystem

@Suite("BMI scale")
struct BMIScaleTests {
    private let adult = BMIScaleLayout(limits: [18.5, 25, 30])
    private let sixtyPlus = BMIScaleLayout(limits: [22, 27])

    @Test("The scale is linear from 15 to 40", arguments: [
        (15.0, 0.0), (18.5, 0.14), (25.0, 0.4), (27.5, 0.5), (30.0, 0.6), (40.0, 1.0)
    ])
    func position(value: Double, expected: Double) {
        #expect(abs(BMIScaleLayout.fraction(of: value) - expected) < 0.0001)
    }

    @Test("Outside 15 to 40 the marker stops at the end", arguments: [
        (9.0, 0.0), (14.9, 0.0), (40.1, 1.0), (130.0, 1.0)
    ])
    func outside(value: Double, expected: Double) {
        #expect(BMIScaleLayout.fraction(of: value) == expected)
    }

    @Test("The marker is never cut at the ends", arguments: [
        (10.0, 10.0), (15.0, 10.0), (27.5, 150.0), (40.0, 290.0), (60.0, 290.0)
    ])
    func markerCenter(value: Double, expected: Double) {
        // 14 wide plus an outline of 3 on each side: 10 from the center to the edge.
        #expect(abs(BMIScaleLayout.markerCenter(of: value, width: 300) - expected) < 0.0001)
    }

    @Test("Ranges fill the width, 2 points apart")
    func adultSegments() {
        let segments = adult.segments(width: 300)

        // Limits at 42, 120 and 180.
        #expect(segments.count == 4)
        expect(segments[0], from: 0, to: 41)
        expect(segments[1], from: 43, to: 119)
        expect(segments[2], from: 121, to: 179)
        expect(segments[3], from: 181, to: 300)
    }

    @Test("From 60 there are three ranges")
    func sixtyPlusSegments() {
        let segments = sixtyPlus.segments(width: 300)

        // Limits at 84 and 144.
        #expect(segments.count == 3)
        expect(segments[0], from: 0, to: 83)
        expect(segments[1], from: 85, to: 143)
        expect(segments[2], from: 145, to: 300)
    }

    @Test("Without room yet, no range has a negative width")
    func noWidth() {
        #expect(adult.segments(width: 0).allSatisfy { $0.width == 0 })
    }

    @Test("Each range has its own color, and none is red")
    func colors() {
        #expect(BMIScaleTone.low.hex == PratoPalette.scaleLow)
        #expect(BMIScaleTone.adequate.hex == PratoPalette.accent)
        #expect(BMIScaleTone.overweight.hex == PratoPalette.warning)
        #expect(BMIScaleTone.obesity.hex == PratoPalette.scaleHigh)
        #expect(BMIScaleTone.allCases.allSatisfy { $0.hex != PratoPalette.destructive })
    }

    private func expect(_ segment: BMIScaleLayout.Segment, from start: Double, to end: Double) {
        #expect(abs(segment.start - start) < 0.0001)
        #expect(abs(segment.start + segment.width - end) < 0.0001)
    }
}
