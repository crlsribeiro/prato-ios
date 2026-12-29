#if DEBUG && canImport(SwiftUI)
import SwiftUI

// The ring of the day with 0, 1, 4 and 20 meals, with and without a goal, in the three sizes.
// Only for previews: the real photos and texts live in the app.

struct DayRingPreview: View {
    let kcal: [Int]
    var goal: Int?
    var size = DayRingSize.standard(availableWidth: 390)

    var body: some View {
        DayRing(kcal: kcal, goal: goal, size: size) { meal in
            Circle()
                .fill(PratoColor.surfaceRaised)
                .overlay { Circle().strokeBorder(PratoColor.textSecondary.opacity(0.4), lineWidth: 1) }
                .overlay {
                    Text(verbatim: "\(meal + 1)")
                        .font(.system(size: size.photoDiameter * 0.35, weight: .semibold))
                        .foregroundStyle(PratoColor.textSecondary)
                }
        } center: {
            if size.numberSize > 0 { center }
        }
    }

    private var center: some View {
        VStack(spacing: 0) {
            Text(verbatim: "Hoje")
            Text(kcal.reduce(0, +), format: .number)
                .font(.system(size: size.numberSize, weight: .bold, design: .rounded))
                .foregroundStyle(PratoColor.textPrimary)
            Text(verbatim: goal.map { "de cerca de\n\(Self.text($0)) kcal" } ?? "kcal")
        }
        .font(.subheadline)
        .multilineTextAlignment(.center)
        .foregroundStyle(PratoColor.textSecondary)
    }

    private static func text(_ kcal: Int) -> String {
        NumberText.integer(kcal, locale: Locale(identifier: "pt_BR"))
    }

    static let days = [[], [480], [320, 610, 140, 480], (1 ... 20).map { $0 % 4 == 0 ? 200 : 40 }]
}

struct DayRingPreviewPage: View {
    var goal: Int?
    var size = DayRingSize.standard(availableWidth: 390)

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                ForEach(DayRingPreview.days, id: \.self) { DayRingPreview(kcal: $0, goal: goal, size: size) }
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical)
        }
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
    }
}

#Preview("0, 1, 4 and 20 meals, with a goal") { DayRingPreviewPage(goal: 1650) }

#Preview("0, 1, 4 and 20 meals, without a goal") { DayRingPreviewPage() }

#Preview("Short iPhone, with a goal") { DayRingPreviewPage(goal: 1650, size: .compact) }

#Preview("Accessibility text, with a goal") { DayRingPreviewPage(goal: 1650, size: .accessibility) }

#Preview("Above the goal") {
    DayRingPreview(kcal: [500, 900, 700], goal: 1650)
        .padding()
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("A meal arrives") {
    @Previewable @State var hasFourth = false
    VStack(spacing: 32) {
        DayRingPreview(kcal: [320, 610, 140] + (hasFourth ? [480] : []), goal: 1650)
        DayRingPreview(kcal: [320, 610, 140] + (hasFourth ? [480] : []), size: .compact)
        Button("Save or undo") { withAnimation(.easeOut(duration: 0.5)) { hasFourth.toggle() } }
    }
    .padding()
    .background(PratoColor.background)
    .preferredColorScheme(.dark)
}
#endif
