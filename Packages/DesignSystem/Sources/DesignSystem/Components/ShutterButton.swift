/// The two sizes of the button, in points.
struct ShutterAppearance: Equatable {
    enum Style {
        case takesPhoto
        case opensCamera
    }

    static let borderWidth = 4.0

    let diameter: Double
    /// The green circle, inside the border and an empty space.
    let fillDiameter: Double
    let systemImage: String?

    init(_ style: Style) {
        switch style {
        case .takesPhoto:
            diameter = 76
            fillDiameter = 64
            systemImage = nil
        case .opensCamera:
            diameter = 88
            fillDiameter = 70
            systemImage = "camera.fill"
        }
    }
}

#if canImport(SwiftUI)
import SwiftUI

/// The green button with a white border: takes the photo in the camera and, larger and with an icon, opens the
/// camera from the home. The caller gives the accessibility label.
public struct ShutterButton: View {
    private let appearance: ShutterAppearance
    private let glows: Bool
    private let action: () -> Void

    /// - Parameters:
    ///   - opensCamera: the size of the home, with the camera icon.
    ///   - glows: a soft light around it, still, to say where to start on an empty day.
    public init(opensCamera: Bool = false, glows: Bool = false, action: @escaping () -> Void) {
        appearance = ShutterAppearance(opensCamera ? .opensCamera : .takesPhoto)
        self.glows = glows
        self.action = action
    }

    public var body: some View {
        Button(action: action) {
            Circle()
                .fill(PratoColor.accent)
                .frame(width: appearance.fillDiameter, height: appearance.fillDiameter)
                .overlay {
                    if let systemImage = appearance.systemImage {
                        Image(systemName: systemImage)
                            // Fixed, like the button: it is a drawing, and the label says it in words.
                            .font(.system(size: 28, weight: .semibold))
                            .foregroundStyle(PratoColor.onAccent)
                    }
                }
                .frame(width: appearance.diameter, height: appearance.diameter)
                .overlay {
                    Circle().strokeBorder(PratoColor.textPrimary, lineWidth: ShutterAppearance.borderWidth)
                }
                .contentShape(Circle())
                .shadow(color: glows ? PratoColor.accent.opacity(0.45) : .clear, radius: 24)
        }
        .buttonStyle(.plain)
    }
}

#Preview("Camera, home and empty day") {
    VStack(spacing: 48) {
        ShutterButton {}
        ShutterButton(opensCamera: true) {}
        ShutterButton(opensCamera: true, glows: true) {}
    }
    .padding(48)
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
