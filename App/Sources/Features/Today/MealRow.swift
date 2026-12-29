import Core
import DesignSystem
import SwiftUI

/// A meal in the day list: round thumbnail, time, calories and the compact confidence badge.
struct MealRow: View {
    let meal: MealRecord

    private var numbers: MealNumbers {
        MealNumbers(meal)
    }

    private var time: String {
        meal.takenAt.formatted(date: .omitted, time: .shortened)
    }

    var body: some View {
        HStack(spacing: 12) {
            MealThumbnail(jpeg: meal.thumbnailJPEG)
                .frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: time)
                    .font(.subheadline)
                    .foregroundStyle(PratoColor.textSecondary)
                kcalText
                    .font(.headline)
                    .foregroundStyle(PratoColor.textPrimary)
            }
            Spacer(minLength: 8)
            ConfidenceBadge(meal.confidence == .weighed ? .weighed : .photo, size: .compact)
        }
        .padding(.vertical, 6)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(accessibilityLabel)
    }

    private var kcalText: Text {
        if let range = numbers.kcalRange {
            return Text("today.meal.kcalRange \(range.lowerBound.formatted()) \(range.upperBound.formatted())")
        }
        return Text("today.meal.kcal \(numbers.kcal.formatted())")
    }

    private var accessibilityLabel: Text {
        if let range = numbers.kcalRange {
            return Text("today.meal.a11y.photo \(time) \(range.lowerBound) \(range.upperBound)")
        }
        return Text("today.meal.a11y.weighed \(time) \(numbers.kcal)")
    }
}

/// Round photo of the meal, or a fork and knife when there is none.
struct MealThumbnail: View {
    let jpeg: Data?
    /// In the home, a meal without a photo has a thin line around, so it does not vanish in the background.
    var isOutlined = false

    /// Decoded once per photo, and not on each frame of an animation. Only in memory.
    private static let decoded: NSCache<NSData, UIImage> = {
        let cache = NSCache<NSData, UIImage>()
        cache.countLimit = 60
        return cache
    }()

    private static func image(_ jpeg: Data) -> UIImage? {
        if let image = decoded.object(forKey: jpeg as NSData) { return image }
        guard let image = UIImage(data: jpeg)?.preparingForDisplay() else { return nil }
        decoded.setObject(image, forKey: jpeg as NSData)
        return image
    }

    var body: some View {
        Group {
            if let jpeg, let image = Self.image(jpeg) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                PratoColor.surfaceRaised
                    .overlay {
                        Image(systemName: "fork.knife")
                            .foregroundStyle(PratoColor.textSecondary)
                    }
                    .overlay {
                        if isOutlined {
                            Circle().strokeBorder(PratoColor.textSecondary.opacity(0.4), lineWidth: 1)
                        }
                    }
            }
        }
        .clipShape(Circle())
        .accessibilityHidden(true)
    }
}
