// Prototype only: "Mandei suas N refeições desta semana para o Apple Saúde." (slice 2c, the "como ele sabia?").
import DesignSystem
import SwiftUI

struct ProtoBackfillBanner: View {
    let meals: [ProtoBackfillMeal]
    var onDismiss: () -> Void = {}

    @State private var absorbed = 0
    @State private var bounces = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver

    private var count: Int { meals.count }
    private var visible: [ProtoBackfillMeal] { Array(meals.prefix(5)) }

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize { thumbnails }
            Image(systemName: "heart.fill")
                .font(.title2)
                .foregroundStyle(ProtoHealthColor.heart)
                .symbolEffect(.bounce, value: bounces)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: title)
                    .font(.subheadline.weight(.semibold))
                    .contentTransition(.numericText())
                Text(verbatim: count == 1 ? "Com o horário da foto." : "Com o horário de cada foto.")
                    .font(.footnote)
                    .foregroundStyle(PratoColor.textSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: .infinity, alignment: .leading)
            .accessibilityElement(children: .combine)
            Button(action: onDismiss) {
                Text(verbatim: "OK").font(.headline).foregroundStyle(PratoColor.accent)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .foregroundStyle(PratoColor.textPrimary)
        .sensoryFeedback(.success, trigger: absorbed == visible.count)
        .task { await absorb() }
    }

    private var title: String {
        let shown = reduceMotion ? count : (absorbed == visible.count ? count : absorbed)
        return count == 1
            ? "Mandei sua refeição desta semana para o Apple Saúde."
            : "Mandei suas \(shown) refeições desta semana para o Apple Saúde."
    }

    /// Thumbnails fanned out; each one slides into the heart.
    private var thumbnails: some View {
        ZStack(alignment: .leading) {
            ForEach(Array(visible.enumerated()), id: \.element.id) { index, meal in
                let isAbsorbed = index < absorbed
                Circle()
                    .fill(meal.tint.gradient)
                    .overlay { Circle().stroke(PratoColor.surfaceRaised, lineWidth: 2) }
                    .overlay {
                        if index == 4, count > 5 {
                            Text(verbatim: "+\(count - 4)").font(.caption2.weight(.bold))
                        }
                    }
                    .frame(width: 28, height: 28)
                    .offset(x: isAbsorbed ? 64 : CGFloat(index) * 12)
                    .scaleEffect(isAbsorbed ? 0.2 : 1)
                    .opacity(isAbsorbed ? 0 : 1)
            }
        }
        .frame(width: 28 + 4 * 12, height: 28, alignment: .leading)
        .accessibilityHidden(true)
    }

    private func absorb() async {
        guard !reduceMotion else { absorbed = visible.count; return }
        try? await Task.sleep(for: .milliseconds(500))
        for index in visible.indices {
            withAnimation(.spring(duration: 0.35)) { absorbed = index + 1 }
            bounces += 1
            try? await Task.sleep(for: .milliseconds(80 + 120))
        }
        // Auto-dismiss after 6 s, except with VoiceOver (closes with "OK").
        guard !voiceOver else { return }
        try? await Task.sleep(for: .seconds(6))
        onDismiss()
    }
}

private struct ProtoBackfillOnToday: View {
    let meals: [ProtoBackfillMeal]
    @State private var shows = true

    var body: some View {
        VStack(spacing: 12) {
            HStack {
                Image(systemName: "chevron.left")
                Spacer()
                Text(verbatim: "Hoje").font(.headline)
                Spacer()
                Image(systemName: "gearshape")
            }
            .padding(.horizontal, 12)
            if shows {
                ProtoBackfillBanner(meals: meals) { shows = false }
                    .transition(.move(edge: .top).combined(with: .opacity))
            }
            Spacer()
            Button { shows = true } label: { Text(verbatim: "Mostrar de novo") }
        }
        .padding(20)
        .animation(.spring(duration: 0.4), value: shows)
        .background(PratoColor.background)
        .foregroundStyle(PratoColor.textPrimary)
        .preferredColorScheme(.dark)
    }
}

#Preview("2c: 7 refeições (+N)") { ProtoBackfillOnToday(meals: ProtoHealthData.weekMeals) }

#Preview("2c: 5 refeições") { ProtoBackfillOnToday(meals: Array(ProtoHealthData.weekMeals.prefix(5))) }

#Preview("2c: 1 refeição") { ProtoBackfillOnToday(meals: Array(ProtoHealthData.weekMeals.prefix(1))) }

#Preview("2c: Dynamic Type XXXL") {
    ProtoBackfillOnToday(meals: Array(ProtoHealthData.weekMeals.prefix(5))).dynamicTypeSize(.accessibility3)
}
