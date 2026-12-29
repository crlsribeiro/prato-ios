import Core
import DesignSystem
import SwiftUI

/// What the "Mandei suas N refeições…" card shows (slice 2c). Plain values, tested without UI.
struct HealthBackfillBannerModel {
    struct Thumbnail: Identifiable, Equatable {
        let id: UUID
        let jpeg: Data?
    }

    static let maxThumbnails = 5
    static let autoDismissDelay: Duration = .seconds(6)
    /// Pause before the first thumbnail moves, and between two of them (80 ms of the design + the spring).
    static let firstStepDelay: Duration = .milliseconds(500)
    static let stepDelay: Duration = .milliseconds(200)

    let count: Int
    let thumbnails: [Thumbnail]

    init(notice: HealthBackfillNotice) {
        count = notice.count
        thumbnails = notice.meals.prefix(Self.maxThumbnails).map { Thumbnail(id: $0.id, jpeg: $0.thumbnailJPEG) }
    }

    /// With more meals than thumbnails, the last thumbnail shows "+N" (N = the ones it stands for).
    var overflow: Int? {
        count > Self.maxThumbnails ? count - (Self.maxThumbnails - 1) : nil
    }

    /// "Com o horário da foto." / "Com o horário de cada foto." (no number, so two keys).
    var bodyKey: String {
        count == 1 ? "health.backfill.body.one" : "health.backfill.body.many"
    }

    /// The number in the title rolls with each thumbnail that enters the heart and ends at the total.
    /// Never below 1, so the plural form never says "0".
    func shownCount(absorbed: Int) -> Int {
        absorbed >= thumbnails.count ? count : max(1, absorbed)
    }

    /// With VoiceOver the card stays until "OK" (design, accessibility).
    static func autoDismisses(voiceOver: Bool) -> Bool {
        !voiceOver
    }
}

/// "Mandei suas N refeições desta semana para o Apple Saúde." The thumbnails slide one by one into
/// the heart, which bounces for each; the number rolls; a success haptic at the end (2c "wow" moment).
struct HealthBackfillBanner: View {
    let notice: HealthBackfillNotice
    let onDismiss: () -> Void

    @State private var absorbed = 0
    @State private var bounces = 0
    @ScaledMetric(relativeTo: .subheadline) private var thumbnailSize: CGFloat = 28
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityVoiceOverEnabled) private var voiceOver
    @Environment(\.dynamicTypeSize) private var typeSize

    private var model: HealthBackfillBannerModel { HealthBackfillBannerModel(notice: notice) }
    private var isDone: Bool { absorbed >= model.thumbnails.count }

    var body: some View {
        HStack(spacing: 12) {
            if !typeSize.isAccessibilitySize { thumbnails }
            Image(systemName: "heart.fill")
                .font(.title2)
                .foregroundStyle(PratoColor.healthHeart)
                .symbolEffect(.bounce, value: bounces)
                .accessibilityHidden(true)
            texts
            Button(action: onDismiss) {
                Text("action.ok")
                    .font(.headline)
                    .foregroundStyle(PratoColor.accent)
                    .frame(minWidth: 44, minHeight: 44)
            }
            .buttonStyle(.plain)
        }
        .padding(.leading, 14)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 20))
        .foregroundStyle(PratoColor.textPrimary)
        .gesture(DragGesture(minimumDistance: 12).onEnded { value in
            if value.translation.height < 0 { onDismiss() }
        })
        .accessibilityAction(.escape, onDismiss)
        .sensoryFeedback(.success, trigger: isDone) { _, done in done }
        .task(id: notice.id) { await play() }
    }

    private var texts: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("health.backfill.title \(model.shownCount(absorbed: absorbed))")
                .font(.subheadline.weight(.semibold))
                .contentTransition(reduceMotion ? .identity : .numericText())
            Text(LocalizedStringKey(model.bodyKey))
                .font(.footnote)
                .foregroundStyle(PratoColor.textSecondary)
        }
        .fixedSize(horizontal: false, vertical: true)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("health.backfill.a11y \(model.count)"))
    }

    /// Thumbnails fanned out; each one slides into the heart.
    private var thumbnails: some View {
        let step = thumbnailSize * 0.43
        return ZStack(alignment: .leading) {
            ForEach(Array(model.thumbnails.enumerated()), id: \.element.id) { index, thumbnail in
                let isAbsorbed = index < absorbed
                MealThumbnail(jpeg: thumbnail.jpeg)
                    .overlay { Circle().stroke(PratoColor.surfaceRaised, lineWidth: 2) }
                    .overlay {
                        if index == HealthBackfillBannerModel.maxThumbnails - 1, let overflow = model.overflow {
                            Text(verbatim: "+\(overflow)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(PratoColor.textPrimary)
                                .frame(maxWidth: .infinity, maxHeight: .infinity)
                                .background(PratoColor.surfaceRaised.opacity(0.8), in: Circle())
                        }
                    }
                    .frame(width: thumbnailSize, height: thumbnailSize)
                    .offset(x: isAbsorbed ? step * 5.5 : CGFloat(index) * step)
                    .scaleEffect(isAbsorbed ? 0.2 : 1)
                    .opacity(isAbsorbed ? 0 : 1)
            }
        }
        .frame(width: thumbnailSize + 4 * step, height: thumbnailSize, alignment: .leading)
        .accessibilityHidden(true)
    }

    private func play() async {
        if voiceOver {
            AccessibilityNotification.Announcement(String(localized: "health.backfill.a11y \(model.count)")).post()
        }
        if reduceMotion {
            absorbed = model.thumbnails.count
        } else {
            try? await Task.sleep(for: HealthBackfillBannerModel.firstStepDelay)
            for index in model.thumbnails.indices {
                withAnimation(.spring(duration: 0.35)) { absorbed = index + 1 }
                bounces += 1
                try? await Task.sleep(for: HealthBackfillBannerModel.stepDelay)
            }
        }
        guard HealthBackfillBannerModel.autoDismisses(voiceOver: voiceOver) else { return }
        do {
            try await Task.sleep(for: HealthBackfillBannerModel.autoDismissDelay)
            onDismiss()
        } catch {
            // Cancelled: the card left the screen before the timer.
        }
    }
}

/// Puts the notice at the top of whatever screen is showing (camera, plate, today).
struct HealthBackfillOverlay: ViewModifier {
    let health: HealthSyncCoordinator?
    /// Settings shows the card as its first section instead.
    var hostedBySettings = false
    /// The end of the top of the home.
    var header: CGFloat?

    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @ScaledMetric(relativeTo: .subheadline) private var pillLineHeight = NoticePlacement.pillLineHeight

    private var notice: HealthBackfillNotice? {
        guard let health, health.isSettingsOpen == hostedBySettings else { return nil }
        return health.backfillNotice
    }

    private var topPadding: CGFloat {
        hostedBySettings ? 8 : NoticePlacement.top(pillLineHeight: pillLineHeight, below: header)
    }

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let notice, let health {
                    HealthBackfillBanner(notice: notice, onDismiss: health.dismissBackfillNotice)
                        .padding(.horizontal, 20)
                        .padding(.top, topPadding)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: notice?.id)
    }
}

extension View {
    /// The 2c notice on top of this view (nothing with the flag off).
    func healthBackfillNotice(
        _ health: HealthSyncCoordinator?,
        hostedBySettings: Bool = false,
        below header: CGFloat? = nil
    ) -> some View {
        modifier(HealthBackfillOverlay(health: health, hostedBySettings: hostedBySettings, header: header))
    }
}

#if DEBUG
private func previewMeals(_ count: Int) -> [MealRecord] {
    (0..<count).map { index in
        MealRecord(
            id: UUID(), takenAt: .now.addingTimeInterval(Double(-index) * 86_400), confidence: .weighed,
            weighedGrams: 480, kcal: 640, kcalLow: 544, kcalHigh: 736, protein: 38, carbs: 72, fat: 21,
            items: [], catalogVersion: "preview"
        )
    }
}

/// Previews close nothing: the card stays on screen.
private func keepOnScreen() {
    // Nothing to close in a preview.
}

#Preview("2c: 7 refeições (+N)") {
    HealthBackfillBanner(notice: HealthBackfillNotice(meals: previewMeals(7)), onDismiss: keepOnScreen)
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("2c: 5 refeições") {
    HealthBackfillBanner(notice: HealthBackfillNotice(meals: previewMeals(5)), onDismiss: keepOnScreen)
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("2c: 1 refeição") {
    HealthBackfillBanner(notice: HealthBackfillNotice(meals: previewMeals(1)), onDismiss: keepOnScreen)
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
}

#Preview("2c: Dynamic Type XXXL") {
    HealthBackfillBanner(notice: HealthBackfillNotice(meals: previewMeals(5)), onDismiss: keepOnScreen)
        .padding(20)
        .background(PratoColor.background)
        .preferredColorScheme(.dark)
        .dynamicTypeSize(.accessibility3)
}
#endif
