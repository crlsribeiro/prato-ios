import DesignSystem
import SwiftUI

/// Glass pill on top of the camera: "Hoje · 1.240 kcal" (or "Hoje" on an empty day). Opens the day list.
struct TodayPill: View {
    let kcal: Int?
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            label
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(PratoColor.textPrimary)
                .shadow(color: .black.opacity(0.5), radius: 3)
                .padding(.horizontal, 16)
                .frame(minHeight: 44)
                .pratoGlass()
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(accessibilityLabel)
    }

    private var label: Text {
        if let kcal {
            return Text("camera.todayPill \(kcal.formatted())")
        }
        return Text("camera.todayPill.empty")
    }

    private var accessibilityLabel: Text {
        if let kcal {
            return Text("camera.a11y.todayPill \(kcal)")
        }
        return Text("camera.a11y.todayPill.empty")
    }
}
