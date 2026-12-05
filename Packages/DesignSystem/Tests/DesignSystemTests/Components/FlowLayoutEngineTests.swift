import Foundation
import Testing
@testable import DesignSystem

@Suite("Flow layout")
struct FlowLayoutEngineTests {
    private func size(_ width: CGFloat, _ height: CGFloat = 44) -> CGSize {
        CGSize(width: width, height: height)
    }

    @Test("Items that fit stay on one line, separated by the spacing")
    func oneLine() {
        let result = FlowLayoutEngine.arrange([size(80), size(100), size(60)], maxWidth: 300, spacing: 8)

        #expect(result.frames.map(\.minX) == [0, 88, 196])
        #expect(result.frames.map(\.minY) == [0, 0, 0])
        #expect(result.size == CGSize(width: 256, height: 44))
    }

    @Test("An item that does not fit moves to the next line")
    func wraps() {
        let result = FlowLayoutEngine.arrange([size(120), size(120), size(120)], maxWidth: 300, spacing: 8)

        #expect(result.frames.map(\.minX) == [0, 128, 0])
        #expect(result.frames.map(\.minY) == [0, 0, 52])
        #expect(result.size == CGSize(width: 248, height: 96))
    }

    @Test("An item exactly as wide as the rest of the line still fits")
    func exactFit() {
        let result = FlowLayoutEngine.arrange([size(146), size(146)], maxWidth: 300, spacing: 8)

        #expect(result.frames.map(\.minY) == [0, 0])
    }

    @Test("A line is as tall as its tallest item")
    func lineHeight() {
        let result = FlowLayoutEngine.arrange([size(100, 44), size(100, 60), size(200, 44)], maxWidth: 220, spacing: 8)

        #expect(result.frames.map(\.minY) == [0, 0, 68])
        #expect(result.size.height == 112)
    }

    @Test("An item wider than the container is clamped to the container width")
    func clampsWideItem() {
        let result = FlowLayoutEngine.arrange([size(500)], maxWidth: 300, spacing: 8)

        #expect(result.frames.first?.width == 300)
        #expect(result.size.width == 300)
    }

    @Test("Single column puts each item on its own line")
    func singleColumn() {
        let result = FlowLayoutEngine.arrange(
            [size(80), size(80)], maxWidth: 300, spacing: 8, singleColumn: true
        )

        #expect(result.frames.map(\.minX) == [0, 0])
        #expect(result.frames.map(\.minY) == [0, 52])
    }

    @Test("Without a width limit everything stays on one line")
    func unlimitedWidth() {
        let result = FlowLayoutEngine.arrange([size(200), size(200)], maxWidth: nil, spacing: 8)

        #expect(result.frames.map(\.minY) == [0, 0])
        #expect(result.size.width == 408)
    }

    @Test("No items take no space")
    func empty() {
        let result = FlowLayoutEngine.arrange([], maxWidth: 300, spacing: 8)

        #expect(result.frames.isEmpty)
        #expect(result.size == .zero)
    }
}
