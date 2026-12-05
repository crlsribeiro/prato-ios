import Foundation

/// Line-breaking math behind `FlowLayout`, kept free of SwiftUI so it is testable anywhere.
/// Items go left to right and wrap to a new line when the next one does not fit.
enum FlowLayoutEngine {
    struct Result: Equatable {
        var frames: [CGRect]
        var size: CGSize
    }

    /// - Parameters:
    ///   - sizes: ideal size of each item, in order.
    ///   - maxWidth: available width, or `nil` for no limit.
    ///   - singleColumn: one item per line (accessibility text sizes).
    static func arrange(
        _ sizes: [CGSize],
        maxWidth: CGFloat?,
        spacing: CGFloat,
        singleColumn: Bool = false
    ) -> Result {
        let limit = maxWidth ?? .infinity
        var frames: [CGRect] = []
        var cursor = CGPoint.zero
        var lineHeight: CGFloat = 0
        var usedWidth: CGFloat = 0

        for size in sizes {
            let width = min(size.width, limit)
            let startsNewLine = cursor.x > 0 && (singleColumn || cursor.x + width > limit)
            if startsNewLine {
                cursor.x = 0
                cursor.y += lineHeight + spacing
                lineHeight = 0
            }
            frames.append(CGRect(x: cursor.x, y: cursor.y, width: width, height: size.height))
            usedWidth = max(usedWidth, cursor.x + width)
            lineHeight = max(lineHeight, size.height)
            cursor.x += width + spacing
        }

        let height = frames.isEmpty ? 0 : cursor.y + lineHeight
        return Result(frames: frames, size: CGSize(width: usedWidth, height: height))
    }
}
