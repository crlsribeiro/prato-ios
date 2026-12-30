import AVFoundation
import Core
import DesignSystem
import PhotosUI
import SwiftUI

/// Full-screen camera: shutter in the middle of a glass bar, library on the left.
/// Without camera (denied, unavailable or simulator) the library is always one tap away.
struct CameraScreen: View {
    @State private var viewModel: CameraViewModel
    private let previewSession: AVCaptureSession?
    private let todayTotal: DayTotal?
    private let startDelay: Duration
    /// The button of the home is still on its way here.
    private let isShutterArriving: Bool
    private let onShutterFrame: (CGRect) -> Void
    private let onOpenToday: () -> Void
    private let onPhoto: (PlatePhoto) -> Void

    @State private var showsLibrary = false
    @State private var libraryItem: PhotosPickerItem?
    @State private var showsHint = true
    /// Which opening of the camera this screen is, to stop only its own.
    @State private var visit: Int?
    @Environment(\.openURL) private var openURL

    init(
        viewModel: CameraViewModel,
        previewSession: AVCaptureSession?,
        todayTotal: DayTotal? = nil,
        startDelay: Duration = .zero,
        isShutterArriving: Bool = false,
        onShutterFrame: @escaping (CGRect) -> Void = { _ in },
        onOpenToday: @escaping () -> Void = {},
        onPhoto: @escaping (PlatePhoto) -> Void
    ) {
        _viewModel = State(initialValue: viewModel)
        self.previewSession = previewSession
        self.todayTotal = todayTotal
        self.startDelay = startDelay
        self.isShutterArriving = isShutterArriving
        self.onShutterFrame = onShutterFrame
        self.onOpenToday = onOpenToday
        self.onPhoto = onPhoto
    }

    var body: some View {
        ZStack {
            PratoColor.background.ignoresSafeArea()
            if viewModel.state.value == .ready, let previewSession {
                CameraPreview(session: previewSession)
                    .ignoresSafeArea()
                    .accessibilityHidden(true)
            }
            VStack(spacing: 0) {
                TodayPill(total: todayTotal, action: onOpenToday)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, NoticePlacement.pillTop)
                center
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                bottomBar
                    .padding(.horizontal, 20)
                    .padding(.bottom, 8)
            }
        }
        .photosPicker(isPresented: $showsLibrary, selection: $libraryItem, matching: .images)
        .task { await start() }
        .task(id: libraryItem) { await loadLibraryItem() }
        .task(id: viewModel.state) { await hideHintAfterDelay() }
        .onChange(of: viewModel.photo) { _, photo in
            guard let photo else { return }
            onPhoto(photo)
            viewModel.photoWasShown()
        }
        .onDisappear {
            guard let visit else { return }
            Task { await viewModel.stop(visit: visit) }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: viewModel.shutterCount)
        .preferredColorScheme(.dark)
    }

    // MARK: Center

    @ViewBuilder
    private var center: some View {
        switch viewModel.state {
        case .loaded:
            if showsHint {
                frameGuide
                    .transition(.opacity)
            }
        case .failed(.cameraDenied):
            scrollableCard {
                PermissionCard(
                    systemImage: "video.slash",
                    title: Text("camera.denied.title"),
                    message: Text(viewModel.makesUpload ? "camera.denied.body.photo" : "camera.denied.body"),
                    primary: .init("action.openSettings", handler: openSettings),
                    secondary: .init("action.pickFromLibrary") { showsLibrary = true }
                )
            }
        case .failed:
            scrollableCard {
                PermissionCard(
                    systemImage: "camera.badge.ellipsis",
                    title: Text("camera.error.title"),
                    message: Text("camera.error.body"),
                    primary: .init("action.pickFromLibrary") { showsLibrary = true },
                    secondary: .init("action.tryAgain") { Task { await startNow() } }
                )
            }
        case .idle, .loading, .empty:
            Color.clear
        }
    }

    private var frameGuide: some View {
        Circle()
            .strokeBorder(PratoColor.textPrimary.opacity(0.3), lineWidth: 1)
            .frame(width: 280, height: 280)
            .overlay {
                Text(viewModel.makesUpload ? "camera.hint.photo" : "camera.hint")
                    .font(.headline)
                    .multilineTextAlignment(.center)
                    .padding(24)
                    .foregroundStyle(PratoColor.textPrimary)
                    .shadow(color: .black.opacity(0.6), radius: 4)
            }
            .allowsHitTesting(false)
    }

    /// Cards grow with Dynamic Type; scrolling keeps both actions reachable.
    private func scrollableCard(@ViewBuilder content: () -> some View) -> some View {
        let card = content()
        return GeometryReader { proxy in
            ScrollView {
                card
                    .padding(24)
                    .frame(maxWidth: .infinity, minHeight: proxy.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
        }
    }

    // MARK: Bottom bar

    private var bottomBar: some View {
        HStack {
            Button {
                showsLibrary = true
            } label: {
                Image(systemName: "photo.on.rectangle")
                    .font(.title2)
                    .frame(width: 48, height: 48)
                    .contentShape(Rectangle())
            }
            .accessibilityLabel(Text("action.pickFromLibrary"))
            Spacer()
            shutter
            Spacer()
            // Reserved for the scale display mode (slice 4).
            Color.clear
                .frame(width: 48, height: 48)
        }
        .padding(16)
        .foregroundStyle(PratoColor.textPrimary)
        .pratoGlass(in: RoundedRectangle(cornerRadius: 32))
    }

    private var shutter: some View {
        ShutterButton { Task { await viewModel.capture() } }
        .disabled(viewModel.state.value != .ready || viewModel.isCapturing)
        .opacity(viewModel.state.error == nil ? 1 : 0.4)
        .skeleton(isActive: viewModel.state.isLoading)
        .opacity(isShutterArriving ? 0 : 1)
        .accessibilityLabel(Text("camera.a11y.shutter"))
        .onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { onShutterFrame($0) }
    }

    // MARK: Actions

    /// `startDelay` keeps the camera request away from the transition that brings this screen.
    private func start() async {
        if startDelay > .zero {
            try? await Task.sleep(for: startDelay)
            guard !Task.isCancelled else { return }
        }
        await startNow()
    }

    private func startNow() async {
        let visit = viewModel.newVisit()
        self.visit = visit
        await viewModel.start(visit: visit)
    }

    private func openSettings() {
        guard let url = URL(string: UIApplication.openSettingsURLString) else { return }
        openURL(url)
    }

    private func loadLibraryItem() async {
        guard let item = libraryItem else { return }
        if let data = try? await item.loadTransferable(type: Data.self) {
            await viewModel.pickedFromLibrary(data)
        }
        libraryItem = nil
    }

    private func hideHintAfterDelay() async {
        guard viewModel.state.value == .ready else { return }
        showsHint = true
        try? await Task.sleep(for: .seconds(2))
        withAnimation(.easeOut(duration: 0.3)) { showsHint = false }
    }
}

#if DEBUG
#Preview("Ready") {
    CameraScreen(viewModel: CameraViewModel(camera: PreviewCamera()), previewSession: nil) { _ in }
}

#Preview("Denied") {
    CameraScreen(viewModel: CameraViewModel(camera: PreviewCamera(status: .denied)), previewSession: nil) { _ in }
}

#Preview("Unavailable (simulator)") {
    CameraScreen(viewModel: CameraViewModel(camera: PreviewCamera(available: false)), previewSession: nil) { _ in }
}

#Preview("Denied, accessibility XXXL") {
    CameraScreen(viewModel: CameraViewModel(camera: PreviewCamera(status: .denied)), previewSession: nil) { _ in }
        .dynamicTypeSize(.accessibility3)
}
#endif
