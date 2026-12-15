import Testing
@testable import Core

@Suite("WeightHabit")
struct WeightHabitTests {
    @Test("The estimate goes first only after the last 3 meals were photo-only (RN8)", .tags(.acceptance), arguments: [
        ([Confidence](), false),
        ([.photo, .photo], false),
        ([.photo, .photo, .photo], true),
        ([.photo, .photo, .weighed], false),
        ([.weighed, .photo, .photo, .photo], false),
        ([.photo, .photo, .photo, .photo], true),
        ([.photo, .photo, .photo, .weighed], true)
    ])
    func prefersEstimate(latest: [Confidence], expected: Bool) {
        #expect(WeightHabit.prefersEstimate(latest: latest) == expected)
    }

    @Test("The streak is 3 meals")
    func streak() {
        #expect(WeightHabit.streak == 3)
    }
}
