import Core
import DesignSystem
import SwiftUI

/// What the home needs from the screens around it.
@MainActor
struct HomeLinks {
    /// Names of the foods in the app language.
    var foodNames: ([FoodID]) -> [String] = { _ in [] }
    /// The ring of the last screen is on its way to the one of the home.
    var isRingArriving = false
    var flights = HomeFlights()
    var onRingPlace: (RingPlace) -> Void = { _ in }
    /// Where the top ends, for the notices to go below it.
    var onHeaderEnd: (CGFloat) -> Void = { _ in }
    var onOpenCamera: () -> Void
}

/// The day: how much the person needs, how much was eaten and where to take a photo. `HomeContent` decides
/// what is said; this only draws it.
struct HomeScreen: View {
    let viewModel: TodayViewModel
    let settings: SettingsInfo
    let name: String?
    let links: HomeLinks

    @State private var showsSettings = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.openURL) private var openURL
    /// Reading it draws the screen again on return: the greeting follows the hour.
    @Environment(\.scenePhase) private var scenePhase

    /// Shorter than this between the top and the bar (iPhone SE), the ring is smaller.
    private static let compactHeight = 560.0
    private static let fadeHeight = 24.0

    private var content: HomeContent? {
        _ = scenePhase
        return viewModel.homeDay(target: settings.goal?.targets(on: viewModel.day))
            .map { HomeContent($0, foodNames: links.foodNames) }
    }

    var body: some View {
        let content = content
        GeometryReader { proxy in
            page(content, size: ringSize(in: proxy.size), visibleArea: visibleArea(proxy.frame(in: .global)))
                .safeAreaInset(edge: .bottom, spacing: 0) { bottom(glows: content?.invite != nil) }
        }
        .background(PratoColor.background.ignoresSafeArea())
        .foregroundStyle(PratoColor.textPrimary)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .easeOut(duration: changeDuration), value: content)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: viewModel.toast)
        .sensoryFeedback(.success, trigger: viewModel.arrivedCount)
        .dayActions(viewModel, settings: settings, showsSettings: $showsSettings)
        // Two taps with two fingers, from anywhere on the screen.
        .accessibilityAction(.magicTap, links.onOpenCamera)
        .task(id: arrival) { await showArrivingMeal() }
        .preferredColorScheme(.dark)
    }

    private func ringSize(in page: CGSize) -> DayRingSize {
        if typeSize.isAccessibilitySize { return .accessibility }
        return page.height - HomeBar.height < Self.compactHeight ? .compact : .standard(availableWidth: page.width)
    }

    private func visibleArea(_ page: CGRect) -> CGRect {
        CGRect(x: page.minX, y: page.minY, width: page.width, height: max(0, page.height - HomeBar.height))
    }

    /// A meal that arrives, always with its toast, takes longer than an undo or another day.
    private var changeDuration: Double {
        (viewModel.toast == nil ? HomeTiming.change : HomeTiming.arrival).seconds
    }

    private struct Arrival: Equatable {
        let mealID: UUID?
        let isFlying: Bool
    }

    private var arrival: Arrival {
        Arrival(mealID: viewModel.arrivingMealID, isFlying: links.flights.photo != nil)
    }

    /// The screen appears with the day as it was. Then the part of the new meal grows and the numbers follow.
    /// When the photo flies, the end of the flight says it.
    private func showArrivingMeal() async {
        guard viewModel.arrivingMealID != nil, links.flights.photo == nil else { return }
        if !reduceMotion { try? await Task.sleep(for: HomeTiming.photo) }
        // Also when the screen left in the meantime: the next time it is not new anymore.
        viewModel.mealArrived()
    }

    // MARK: Page

    private func page(_ content: HomeContent?, size: DayRingSize, visibleArea: CGRect) -> some View {
        List {
            Group {
                if let content {
                    HomeHeader(top: content.top, name: name) { showsSettings = true }
                        .padding(.top, 8)
                        // The height, and not the place, which moves when the page scrolls.
                        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { links.onHeaderEnd($0) }
                    if viewModel.storageIsTemporary { TemporaryStorageBanner().padding(.top, 16) }
                    if settings.goal?.state == .unreadable { goalError.padding(.top, 8) }
                    day(content, size: size, visibleArea: visibleArea)
                } else {
                    HomeSkeleton(size: size).padding(.top, 72)
                }
            }
            .listRowInsets(EdgeInsets(top: 0, leading: 24, bottom: 0, trailing: 24))
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
        }
        .listStyle(.plain)
        .environment(\.defaultMinListRowHeight, 1)
        .scrollContentBackground(.hidden)
    }

    @ViewBuilder
    private func day(_ content: HomeContent, size: DayRingSize, visibleArea: CGRect) -> some View {
        if let center = content.center {
            HomeRing(
                content: content,
                center: center,
                size: size,
                isHidden: links.isRingArriving,
                day: viewModel.day,
                visibleArea: visibleArea,
                flights: links.flights,
                onPlace: links.onRingPlace,
                onOpenCamera: links.onOpenCamera
            )
            // The photos go over the edge: the space they need is already around the ring.
            .padding(.top, 24 - size.overflow)
            if let water = content.water { HomeWaterCard(water: water).padding(.top, 24 - size.overflow) }
            if let invite = content.invite {
                Text(LocalizedStringKey(invite.inviteKey))
                    .foregroundStyle(PratoColor.textSecondary)
                    .multilineTextAlignment(.center)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 24)
            }
            if content.isPast { backToToday(isEmpty: content.meals.isEmpty) }
            ForEach(content.meals) { mealRow($0) }
            if let macros = content.macros { HomeMacrosLine(macros: macros).padding(.vertical, 16) }
        } else {
            PermissionCard(
                systemImage: "exclamationmark.triangle",
                title: Text("today.loadError.title"),
                message: Text("today.loadError.body"),
                primary: .init("action.tryAgain", handler: viewModel.load)
            )
            .frame(maxWidth: .infinity)
            .padding(.vertical, 24)
        }
    }

    private func mealRow(_ meal: HomeMeal) -> some View {
        HomeMealRow(meal: meal)
            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                Button("today.delete", role: .destructive) { viewModel.askToDelete(meal.record) }
            }
            .contextMenu {
                Button("today.delete", systemImage: "trash", role: .destructive) {
                    viewModel.askToDelete(meal.record)
                }
            }
            .accessibilityAction(named: Text("today.delete")) { viewModel.askToDelete(meal.record) }
    }

    private func backToToday(isEmpty: Bool) -> some View {
        VStack(spacing: 4) {
            if isEmpty { Text("today.empty.pastTitle").font(.title3.weight(.semibold)) }
            textButton("today.backToToday", action: viewModel.showToday)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: .infinity)
    }

    private var goalError: some View {
        VStack(alignment: .leading, spacing: 0) {
            Label {
                Text("home.goalError").fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "exclamationmark.triangle").foregroundStyle(PratoColor.warning)
            }
            .font(.subheadline)
            .foregroundStyle(PratoColor.textSecondary)
            textButton("action.tryAgain") { settings.goal?.refresh() }
        }
    }

    private func textButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundStyle(PratoColor.accent)
                .frame(minHeight: 44)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    // MARK: Bottom

    private func bottom(glows: Bool) -> some View {
        VStack(spacing: 8) {
            if let toast = viewModel.toast {
                SaveToastView(
                    phase: toast.phase,
                    onUndo: viewModel.undoSave,
                    onOpenSettings: openSettings,
                    onTap: viewModel.toastTapped
                )
                .padding(.horizontal, 20)
                .transition(reduceMotion ? .opacity : .move(edge: .bottom).combined(with: .opacity))
            }
            HomeBar(
                canGoForward: viewModel.canGoForward,
                glows: glows,
                isButtonAway: links.flights.button != nil,
                onButtonFrame: { links.flights.homeButton = $0 },
                onPrevious: viewModel.showPreviousDay,
                onNext: viewModel.showNextDay,
                onOpenCamera: links.onOpenCamera
            )
            .padding(.horizontal, 24)
        }
        .frame(maxWidth: .infinity)
        .background {
            // The list fades just above the bar, so no text is read behind the buttons.
            VStack(spacing: 0) {
                LinearGradient(
                    colors: [PratoColor.background.opacity(0), PratoColor.background],
                    startPoint: .top,
                    endPoint: .bottom
                )
                .frame(height: Self.fadeHeight)
                PratoColor.background
            }
            .padding(.top, -Self.fadeHeight)
            .ignoresSafeArea()
            .allowsHitTesting(false)
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }
}
