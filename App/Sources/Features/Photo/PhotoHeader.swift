import DesignSystem
import SwiftUI

/// The photo itself, always the same view: large while it is analyzed, with an arc of light going around, and
/// small on top of the result, where the arc closes.
struct PhotoHeader: View {
    let photo: PlatePhoto
    let phase: PhotoPlateViewModel.Phase
    let photoLink: PlatePhotoLink
    let onCancel: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isWaiting: Bool {
        if case .waiting = phase { true } else { false }
    }

    private var diameter: CGFloat {
        switch phase {
        case .waiting: 270
        case .asking, .problem: 96
        case .result: 72
        }
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            image
                .frame(width: diameter, height: diameter)
                .clipShape(Circle())
                .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { photoLink.onFrame($0) }
                .overlay { arc.padding(isWaiting ? -10 : -5) }
                .opacity(photoLink.isAway ? 0 : 1)
                .accessibilityElement()
                .accessibilityLabel(Text("plate.a11y.photo"))
                .accessibilityAddTraits(.isImage)
                .padding(.top, isWaiting ? 64 : 8)
                .frame(maxWidth: .infinity)
            Button(action: onCancel) {
                Image(systemName: "xmark")
                    .font(.headline)
                    // Larger does not fit in the circle.
                    .dynamicTypeSize(...DynamicTypeSize.accessibility1)
                    .frame(width: 44, height: 44)
                    .pratoGlass(in: Circle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(Text("plate.a11y.cancel"))
            .accessibilitySortPriority(1)
        }
        .padding(.top, 8)
    }

    /// The photo that is sent, or the small one if it could not be made.
    @ViewBuilder
    private var image: some View {
        if let data = photo.upload?.jpeg ?? photo.thumbnailJPEG, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
        } else {
            PratoColor.surfaceRaised
        }
    }

    /// Stops where it is with Reduce Motion.
    private var arc: some View {
        TimelineView(.animation(paused: !isWaiting || reduceMotion)) { context in
            Circle()
                .trim(from: 0, to: phase == .result ? 1 : 0.28)
                .stroke(PratoColor.accent, style: StrokeStyle(lineWidth: isWaiting ? 6 : 3, lineCap: .round))
                .rotationEffect(.degrees(reduceMotion ? -90 : Self.angle(at: context.date)))
        }
        .opacity(isWaiting || phase == .result ? 1 : 0)
        .accessibilityHidden(true)
    }

    /// One turn every 1.6 s.
    private static func angle(at date: Date) -> Double {
        let turn = 1.6
        return date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: turn) / turn * 360
    }
}
