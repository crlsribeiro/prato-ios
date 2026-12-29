import DesignSystem
import SwiftUI

/// Draws a flight until it lands. The content fills the size it is given.
private struct FrameFlightView<Content: View>: View {
    let flight: FrameFlight
    let onDone: () -> Void
    @ViewBuilder let content: Content

    var body: some View {
        GeometryReader { proxy in
            let origin = proxy.frame(in: .global).origin
            content
                .frame(width: flight.frame.width, height: flight.frame.height)
                .position(x: flight.frame.midX - origin.x, y: flight.frame.midY - origin.y)
                .animation(.easeInOut(duration: flight.duration.seconds), value: flight.isLanding)
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
        .accessibilityHidden(true)
        .task(id: flight.isLanding) {
            // Without a place to land on, it must not stay over the next screen.
            do {
                try await Task.sleep(for: flight.isLanding ? flight.duration : LoginTiming.cameraStartDelay)
                onDone()
            } catch {
                // The place appeared: the next task finishes it.
            }
        }
    }
}

/// The camera button of the home while it becomes the shutter: smaller, and without the icon.
private struct FlyingShutter: View {
    let isLanding: Bool

    var body: some View {
        ZStack {
            Circle()
                .fill(PratoColor.accent)
                .padding(isLanding ? 6 : 9)
            Image(systemName: "camera.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(PratoColor.onAccent)
                .opacity(isLanding ? 0 : 1)
            Circle().strokeBorder(PratoColor.textPrimary, lineWidth: 4)
        }
    }
}

private struct HomeFlightsLayer: ViewModifier {
    let flights: HomeFlights
    let router: AppRouter

    /// What must not change while the photo lands.
    private struct Place: Equatable {
        let screen: AppRouter.Screen
        let day: Date
        let isArriving: Bool
    }

    func body(content: Content) -> some View {
        content
            .overlay {
                if let photo = flights.photo {
                    FrameFlightView(flight: photo, onDone: photoEnded) {
                        MealThumbnail(jpeg: flights.photoJPEG)
                    }
                    // The one of the ring takes its place in the same frame.
                    .transition(.identity)
                }
            }
            .overlay {
                if let button = flights.button {
                    FrameFlightView(flight: button, onDone: flights.buttonEnded) {
                        FlyingShutter(isLanding: button.isLanding)
                    }
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
                }
            }
            .animation(.easeOut(duration: LoginTiming.fade.seconds), value: flights.button == nil)
            .onChange(of: Place(
                screen: router.screen, day: router.today.day, isArriving: router.today.arrivingMealID != nil
            )) {
                if flights.dayChanged() { router.today.mealArrived() }
            }
    }

    private func photoEnded() {
        flights.photoEnded()
        router.today.mealArrived()
    }
}

extension View {
    /// The photo and the camera button, above the screens.
    func homeFlights(_ flights: HomeFlights, router: AppRouter) -> some View {
        modifier(HomeFlightsLayer(flights: flights, router: router))
    }
}
