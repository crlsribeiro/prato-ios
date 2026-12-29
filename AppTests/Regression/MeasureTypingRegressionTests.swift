import SwiftUI
import Testing
import UIKit
@testable import Prato

/// The number fields of "Sobre você" (#90), typed into on the real screen: what shows is what is kept.
@MainActor
@Suite("Regression · Typing the measures", .serialized)
struct MeasureTypingRegressionTests {
    private let rig: QuestionnaireTestRig

    init() throws {
        rig = try QuestionnaireTestRig()
    }

    @Test("A refused digit does not stay on screen", .tags(.regression), arguments: [
        (MeasuresForm.Field.age, "1234", "123"), (.height, "1655", "165"), (.weight, "68,12", "68,1")
    ])
    func refusedCharacter(field: MeasuresForm.Field, typed: String, kept: String) async throws {
        let screen = try MeasuresOnScreen(rig)
        defer { screen.close() }
        let input = try await screen.focus(field)

        for character in typed {
            input.insertText(String(character))
            await screen.settle()
        }

        #expect(screen.stored(field) == kept)
        #expect(input.text == kept)
    }

    @Test("Typing faster than the screen redraws keeps every digit", .tags(.regression), arguments: [
        (MeasuresForm.Field.age, "42"), (.height, "165"), (.weight, "68,1")
    ])
    func fastTyping(field: MeasuresForm.Field, typed: String) async throws {
        let screen = try MeasuresOnScreen(rig)
        defer { screen.close() }
        let input = try await screen.focus(field)

        // Without giving the screen a chance to redraw between the keys.
        for character in typed { input.insertText(String(character)) }
        await screen.settle()

        #expect(screen.stored(field) == typed)
        #expect(input.text == typed)
    }

    @Test("Typing fast past the limit also shows only what is kept", .tags(.regression))
    func fastTypingPastTheLimit() async throws {
        let screen = try MeasuresOnScreen(rig)
        defer { screen.close() }
        let input = try await screen.focus(.age)

        for character in "1234" { input.insertText(String(character)) }
        await screen.settle()

        #expect(screen.stored(.age) == "123")
        #expect(input.text == "123")
    }
}

/// "Sobre você" in a window of its own, with the system text fields in reach.
@MainActor
private final class MeasuresOnScreen {
    private let model: QuestionnaireModel
    private let window: UIWindow

    init(_ rig: QuestionnaireTestRig) throws {
        model = rig.makeModel(rig.goal.makeBook())
        let scene = try #require(UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.first)
        window = UIWindow(windowScene: scene)
        window.rootViewController = UIHostingController(rootView: MeasuresStep(model: model))
        window.makeKeyAndVisible()
    }

    /// Gives the keyboard back to the app.
    func close() {
        window.endEditing(true)
        window.isHidden = true
    }

    func stored(_ field: MeasuresForm.Field) -> String {
        switch field {
        case .age: model.form.age
        case .height: model.form.height
        case .weight: model.form.weight
        case .sex: model.form.sex?.rawValue ?? ""
        }
    }

    /// The text field of a measure, ready to type.
    func focus(_ field: MeasuresForm.Field) async throws -> UITextField {
        await settle()
        let order: [MeasuresForm.Field] = [.age, .height, .weight]
        let inputs = Self.textFields(in: window)
        try #require(inputs.count == order.count)
        let input = try inputs[#require(order.firstIndex(of: field))]
        #expect(input.becomeFirstResponder())
        await settle()
        return input
    }

    /// Lets the screen redraw.
    func settle() async {
        try? await Task.sleep(for: .milliseconds(200))
    }

    /// From top to bottom, then from left to right, as they are read.
    private static func textFields(in view: UIView) -> [UITextField] {
        func all(in view: UIView) -> [UITextField] {
            view.subviews.flatMap { ($0 as? UITextField).map { [$0] } ?? all(in: $0) }
        }
        func position(_ input: UITextField) -> CGPoint { input.convert(input.bounds, to: nil).origin }
        return all(in: view).sorted {
            let (first, second) = (position($0), position($1))
            return abs(first.y - second.y) > 20 ? first.y < second.y : first.x < second.x
        }
    }
}
