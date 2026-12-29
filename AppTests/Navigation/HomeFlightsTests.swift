import Core
import CoreGraphics
import Foundation
import Testing
@testable import Prato

/// The photo that goes from the plate to the ring, and the button that becomes the shutter.
@MainActor
@Suite("Navigation · Flights of the home")
struct HomeFlightsTests {
    private let photo = CGRect(x: 177, y: 110, width: 48, height: 48)
    private let place = CGRect(x: 300, y: 250, width: 54, height: 54)
    private let button = CGRect(x: 157, y: 740, width: 88, height: 88)
    private let shutter = CGRect(x: 163, y: 750, width: 76, height: 76)
    private let flights = HomeFlights()

    private func meal(hasPhoto: Bool = true) -> MealRecord {
        MealRecord(
            id: UUID(), takenAt: Date(timeIntervalSince1970: 0), confidence: .weighed, weighedGrams: 400,
            kcal: 480, kcalLow: 480, kcalHigh: 480, protein: 1, carbs: 1, fat: 1, items: [],
            catalogVersion: "test", thumbnailJPEG: hasPhoto ? Data([1]) : nil
        )
    }

    @Test("The photo leaves from the plate and lands where the ring says")
    func photoLands() {
        let meal = meal()
        flights.platePhoto = photo

        #expect(flights.photoLeaves(with: meal, reduceMotion: false))
        #expect(flights.photo?.frame == photo)
        #expect(flights.photo?.isLanding == false)

        flights.photoPlaceFound(place)
        #expect(flights.photo?.isLanding == true)
        #expect(flights.photo?.frame == place)
        #expect(flights.landedMealID == nil)

        flights.photoEnded()
        #expect(flights.photo == nil)
        #expect(flights.landedMealID == meal.id)
    }

    @Test("Reduzir Movimento, refeição sem foto ou lugar desconhecido: só o fade")
    func onlyFade() {
        #expect(!flights.photoLeaves(with: meal(), reduceMotion: false))

        flights.platePhoto = photo.offsetBy(dx: 0, dy: -200)
        #expect(!flights.photoLeaves(with: meal(), reduceMotion: false))

        flights.platePhoto = photo
        #expect(!flights.photoLeaves(with: meal(), reduceMotion: true))
        #expect(!flights.photoLeaves(with: meal(hasPhoto: false), reduceMotion: false))
        #expect(flights.photo == nil)
        #expect(flights.landedMealID == nil)
    }

    @Test("The ring has no place for it on screen: it never lands, and the meal appears with a fade")
    func unknownDestination() {
        flights.platePhoto = photo
        #expect(flights.photoLeaves(with: meal(), reduceMotion: false))

        flights.photoPlaceFound(nil)

        #expect(flights.photo == nil)
        #expect(flights.landedMealID == nil)
    }

    @Test("Undone or on another day in the middle: it leaves at once, without landing")
    func interrupted() {
        flights.platePhoto = photo
        #expect(flights.photoLeaves(with: meal(), reduceMotion: false))
        // The home is only now taking the place of the plate.
        flights.dayChanged()
        #expect(flights.photo != nil)

        flights.photoPlaceFound(place)
        flights.dayChanged()

        #expect(flights.photo == nil)
        #expect(flights.landedMealID == nil)
    }

    @Test("The next meal does not inherit the last landing")
    func nextMeal() {
        flights.platePhoto = photo
        _ = flights.photoLeaves(with: meal(), reduceMotion: false)
        flights.photoPlaceFound(place)
        flights.photoEnded()

        _ = flights.photoLeaves(with: meal(hasPhoto: false), reduceMotion: false)

        #expect(flights.landedMealID == nil)
    }

    @Test("Home → câmera: o botão vai até o lugar do obturador, sem repetir")
    func buttonToShutter() {
        #expect(!flights.buttonLeaves(reduceMotion: false))
        flights.homeButton = button
        #expect(!flights.buttonLeaves(reduceMotion: true))

        #expect(flights.buttonLeaves(reduceMotion: false))
        flights.shutterFound(shutter)
        #expect(flights.button?.frame == shutter)

        flights.buttonEnded()
        #expect(flights.button == nil)
    }
}
