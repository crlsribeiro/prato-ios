import Core
import DesignSystem
import SwiftUI

/// What was logged on a day and its total. The main action is the camera button.
struct TodayScreen: View {
    @State private var viewModel: TodayViewModel
    private let catalogVersion: String
    private let onOpenCamera: () -> Void

    @State private var showsSettings = false
    /// Height of the toast + camera button, so the last row is never under them.
    @State private var bottomAreaHeight: CGFloat = 140
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL

    init(viewModel: TodayViewModel, catalogVersion: String, onOpenCamera: @escaping () -> Void) {
        _viewModel = State(initialValue: viewModel)
        self.catalogVersion = catalogVersion
        self.onOpenCamera = onOpenCamera
    }

    /// The empty today already shows a big camera button in the middle.
    private var showsFloatingCamera: Bool {
        !(viewModel.state == .empty && viewModel.isToday)
    }

    var body: some View {
        ZStack(alignment: .bottom) {
            PratoColor.background.ignoresSafeArea()
            VStack(spacing: 8) {
                DayBar(
                    title: viewModel.title,
                    canGoForward: viewModel.canGoForward,
                    onPrevious: viewModel.showPreviousDay,
                    onNext: viewModel.showNextDay,
                    onSettings: { showsSettings = true }
                )
                .padding(.horizontal, 12)
                if viewModel.storageIsTemporary {
                    TemporaryStorageBanner()
                        .padding(.horizontal, 20)
                }
                content
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            bottomArea
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { bottomAreaHeight = $0 }
        }
        .foregroundStyle(PratoColor.textPrimary)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: viewModel.state)
        .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4), value: viewModel.toast)
        .sensoryFeedback(.success, trigger: viewModel.savedCount)
        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.healthSavedCount)
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { viewModel.appMovedToBackground() }
        }
        .onChange(of: viewModel.toast?.phase) { _, phase in
            SaveToastAnnouncer.announce(phase)
        }
        .onAppear {
            if viewModel.state == .idle { viewModel.load() }
        }
        .sheet(isPresented: $showsSettings) {
            SettingsSheet(catalogVersion: catalogVersion, health: viewModel.health)
        }
        .confirmationDialog(
            Text("today.delete.title"),
            isPresented: deletionIsAsked,
            titleVisibility: .visible
        ) {
            Button("today.delete", role: .destructive, action: viewModel.confirmDelete)
            Button("action.cancel", role: .cancel) {}
        } message: {
            if viewModel.deletionMentionsHealth {
                Text("today.delete.healthMessage")
            }
        }
        .alert(Text(LocalizedStringKey(AppError.storageFailed.localizationKey)), isPresented: actionErrorIsShown) {
            Button("action.ok", role: .cancel) {}
        }
        .preferredColorScheme(.dark)
    }

    // MARK: Content by state

    @ViewBuilder
    private var content: some View {
        switch viewModel.state {
        case let .loaded(summary):
            mealList(summary)
        case .empty:
            emptyDay
        case .failed:
            ScrollView {
                PermissionCard(
                    systemImage: "exclamationmark.triangle",
                    title: Text("today.loadError.title"),
                    message: Text("today.loadError.body"),
                    primary: .init("action.tryAgain", handler: viewModel.load)
                )
                .padding(24)
            }
        case .idle, .loading:
            loadingSkeleton
        }
    }

    private func mealList(_ summary: DaySummary) -> some View {
        List {
            DaySummaryHeader(summary: summary)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
            ForEach(summary.meals) { meal in
                MealRow(meal: meal)
                    .listRowBackground(Color.clear)
                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                        Button("today.delete", role: .destructive) { viewModel.askToDelete(meal) }
                    }
                    .accessibilityAction(named: Text("today.delete")) { viewModel.askToDelete(meal) }
            }
            // Room so the last row is not under the camera button and the toast.
            Color.clear
                .frame(height: max(bottomAreaHeight, 140))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .accessibilityHidden(true)
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
    }

    private var emptyDay: some View {
        ScrollView {
            VStack(spacing: 16) {
                Image(systemName: "fork.knife.circle")
                    .font(.system(size: viewModel.isToday ? 72 : 48))
                    .foregroundStyle(PratoColor.accent)
                    .accessibilityHidden(true)
                if viewModel.isToday {
                    Text("today.empty.title")
                        .font(.title3.weight(.semibold))
                    Text("today.empty.body")
                        .font(.subheadline)
                        .foregroundStyle(PratoColor.textSecondary)
                    PrimaryActionButton("today.cta.camera", systemImage: "camera.fill", action: onOpenCamera)
                        .padding(.top, 8)
                } else {
                    Text("today.empty.pastTitle")
                        .font(.title3.weight(.semibold))
                    Button("today.backToToday", action: viewModel.showToday)
                        .font(.headline)
                        .foregroundStyle(PratoColor.accent)
                        .frame(minHeight: 44)
                }
            }
            .multilineTextAlignment(.center)
            .padding(32)
            .padding(.top, 48)
        }
    }

    private var loadingSkeleton: some View {
        VStack(spacing: 16) {
            DaySummaryHeader(summary: DaySummary(meals: []))
            ForEach(0..<3, id: \.self) { _ in
                MealRow(meal: Self.placeholderMeal)
            }
        }
        .padding(.horizontal, 20)
        .skeleton(isActive: true)
        .frame(maxHeight: .infinity, alignment: .top)
    }

    // MARK: Bottom: toast and camera

    private var bottomArea: some View {
        VStack(spacing: 12) {
            if let toast = viewModel.toast {
                SaveToastView(
                    phase: toast.phase,
                    onUndo: viewModel.undoSave,
                    onOpenSettings: openSettings,
                    onTap: viewModel.toastTapped
                )
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }
            if showsFloatingCamera {
                Button(action: onOpenCamera) {
                    Label("today.cta.camera", systemImage: "camera.fill")
                }
                .buttonStyle(PrimaryActionButtonStyle())
            }
        }
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    // MARK: Bindings

    private var deletionIsAsked: Binding<Bool> {
        Binding(
            get: { viewModel.mealPendingDeletion != nil },
            set: { isShown in if !isShown { viewModel.mealPendingDeletion = nil } }
        )
    }

    private var actionErrorIsShown: Binding<Bool> {
        Binding(
            get: { viewModel.actionError != nil },
            set: { isShown in if !isShown { viewModel.actionError = nil } }
        )
    }

    private static let placeholderMeal = MealRecord(
        id: UUID(),
        takenAt: .now,
        confidence: .weighed,
        weighedGrams: 482,
        kcal: 640,
        kcalLow: 540,
        kcalHigh: 740,
        protein: 38,
        carbs: 72,
        fat: 21,
        items: [],
        catalogVersion: ""
    )
}
