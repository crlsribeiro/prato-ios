import Core
import DesignSystem
import SwiftUI

/// What the two screens of the day do in the same way: load, Settings, asking before deleting, the storage
/// error, and what the toast does outside of itself.
private struct DayActions: ViewModifier {
    let viewModel: TodayViewModel
    let settings: SettingsInfo
    @Binding var showsSettings: Bool

    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content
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
                SettingsSheet(info: settings, today: viewModel)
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
            .alert(
                Text(LocalizedStringKey(AppError.storageFailed.localizationKey)), isPresented: actionErrorIsShown
            ) {
                Button("action.ok", role: .cancel) {}
            }
    }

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
}

extension View {
    func dayActions(
        _ viewModel: TodayViewModel,
        settings: SettingsInfo,
        showsSettings: Binding<Bool>
    ) -> some View {
        modifier(DayActions(viewModel: viewModel, settings: settings, showsSettings: showsSettings))
    }
}
