import Core
import CoreGraphics
import Foundation
import Observation

/// A view on its way from one screen to the next, above both, in global coordinates.
struct FrameFlight: Equatable {
    let origin: CGRect
    /// Known when the next screen is there.
    var destination: CGRect?
    let duration: Duration

    /// `nil`: only a fade, with Reduce Motion or when the view is not on screen.
    init?(from origin: CGRect?, lasting duration: Duration, reduceMotion: Bool) {
        guard let origin, origin.width > 0, origin.minY >= 0, !reduceMotion else { return nil }
        self.origin = origin
        self.duration = duration
    }

    var isLanding: Bool { destination != nil }
    var frame: CGRect { destination ?? origin }
}

/// What flies to and from the home: the photo of the plate to the ring, and the camera button to the shutter.
/// The screens say where things are; without a place, there is only a fade.
@MainActor
@Observable
final class HomeFlights {
    private(set) var photo: FrameFlight?
    private(set) var photoJPEG: Data?
    private(set) var button: FrameFlight?
    /// Its photo flew and is already in its place: the ring shows it without a fade.
    private(set) var landedMealID: UUID?

    /// Where the photo of the plate and the camera button of the home are.
    @ObservationIgnored var platePhoto: CGRect?
    @ObservationIgnored var homeButton: CGRect?
    @ObservationIgnored private var flyingMealID: UUID?

    // MARK: Plate → home

    /// `false` when there is nothing to fly: the meal appears in the ring with a fade.
    func photoLeaves(with meal: MealRecord, reduceMotion: Bool) -> Bool {
        landedMealID = nil
        guard let jpeg = meal.thumbnailJPEG else { return false }
        photo = FrameFlight(from: platePhoto, lasting: HomeTiming.photo, reduceMotion: reduceMotion)
        photoJPEG = jpeg
        flyingMealID = meal.id
        return photo != nil
    }

    /// `nil`: the ring is there, but this photo has no place on screen.
    func photoPlaceFound(_ place: CGRect?) {
        guard photo != nil else { return }
        if let place { photo?.destination = place } else { photo = nil }
    }

    func photoEnded() {
        if photo?.isLanding == true { landedMealID = flyingMealID }
        photo = nil
    }

    /// Undone, on another day or on another screen: it has nowhere to land. `true` if it was on its way.
    @discardableResult
    func dayChanged() -> Bool {
        // Not yet landing, the change is the home itself taking the place of the plate.
        guard photo?.isLanding == true else { return false }
        photo = nil
        return true
    }

    // MARK: Home → camera

    func buttonLeaves(reduceMotion: Bool) -> Bool {
        button = FrameFlight(from: homeButton, lasting: HomeTiming.button, reduceMotion: reduceMotion)
        return button != nil
    }

    func shutterFound(_ place: CGRect) {
        button?.destination = place
    }

    func buttonEnded() {
        button = nil
    }
}

/// How long each part of the home takes (design: "Salvar e desfazer" and "Transição do anel").
enum HomeTiming {
    static let photo: Duration = .milliseconds(450)
    /// Then the part of the new meal grows and the numbers follow.
    static let arrival: Duration = .milliseconds(500)
    /// Undo, delete and another day.
    static let change: Duration = .milliseconds(300)
    static let button: Duration = .milliseconds(300)
}
