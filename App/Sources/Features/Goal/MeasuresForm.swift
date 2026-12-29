import Core

/// What is typed in "Sobre você", with the mistakes to show. Only in memory: nothing here is saved.
struct MeasuresForm: Equatable {
    /// In the order of the screen: the age first, so that someone under 18 stops there (RN9).
    enum Field: Hashable, CaseIterable {
        case age
        case height
        case weight
        case sex
    }

    private(set) var age = ""
    private(set) var height = ""
    private(set) var weight = ""
    private(set) var sex: BiologicalSex?
    /// The other fields are closed and empty. Changes when leaving the age, never while typing.
    private(set) var isMinor = false
    /// Goes up with each new mistake shown, for the haptic.
    private(set) var warnings = 0
    private var invalid: Set<Field> = []

    init() {}

    /// To answer again, as it is kept.
    init(_ body: BodyMeasures, decimalSeparator: String) {
        age = "\(body.age)"
        height = "\(body.heightCm)"
        let decimal = body.weightTenths % 10
        weight = "\(body.weightTenths / 10)" + (decimal == 0 ? "" : "\(decimalSeparator)\(decimal)")
        sex = body.sex
        isMinor = isUnderage
    }

    // MARK: Reading

    /// The first mistake, in the order of the screen: its message is the one that shows.
    var error: Field? {
        Field.allCases.first(where: invalid.contains)
    }

    /// Nothing typed or chosen.
    var isEmpty: Bool {
        Field.allCases.allSatisfy(isEmpty)
    }

    func isInvalid(_ field: Field) -> Bool {
        invalid.contains(field)
    }

    /// `nil` until everything is right, and always under 18.
    var body: BodyMeasures? {
        guard !isUnderage,
              let age = MeasureInput.age(age),
              let heightCm = MeasureInput.heightCm(height),
              let weightTenths = MeasureInput.weightTenths(weight),
              let sex
        else { return nil }
        return BodyMeasures(age: age, heightCm: heightCm, weightTenths: weightTenths, sex: sex)
    }

    /// Where "Próximo" goes. `nil`: the keyboard closes.
    func field(after field: Field) -> Field? {
        switch field {
        case .age: isMinor ? nil : .height
        case .height: .weight
        case .weight, .sex: nil
        }
    }

    // MARK: Changing

    mutating func type(_ text: String, in field: Field) {
        guard !isMinor || field == .age else { return }
        switch field {
        case .age: age = MeasureInput.filtered(text, previous: age, field: .age)
        case .height: height = MeasureInput.filtered(text, previous: height, field: .height)
        case .weight: weight = MeasureInput.filtered(text, previous: weight, field: .weight)
        case .sex: return
        }
        if isAccepted(field) { invalid.remove(field) }
    }

    mutating func choose(_ sex: BiologicalSex) {
        guard !isMinor else { return }
        self.sex = sex
        invalid.remove(.sex)
    }

    /// The person went to another field. An empty one is not a mistake yet.
    mutating func leave(_ field: Field) {
        tidy(field)
        if field == .age { closeOrOpenFields() }
        guard !isEmpty(field), !isAccepted(field), !invalid.contains(field) else { return }
        invalid.insert(field)
        warnings += 1
    }

    /// "Continuar". Returns the first field to fix, or `nil` to go on.
    mutating func check() -> Field? {
        Field.allCases.forEach { tidy($0) }
        closeOrOpenFields()
        invalid = isMinor ? [] : Set(Field.allCases.filter { !isAccepted($0) })
        if !invalid.isEmpty { warnings += 1 }
        return error
    }

    // MARK: Helpers

    private var isUnderage: Bool {
        MeasureInput.age(age).map { $0 < GoalCalculator.minimumAge } ?? false
    }

    private mutating func closeOrOpenFields() {
        isMinor = isUnderage
        guard isMinor else { return }
        height = ""
        weight = ""
        sex = nil
        invalid = []
    }

    /// "1,65" becomes "165", and "68," becomes "68".
    private mutating func tidy(_ field: Field) {
        switch field {
        case .height:
            if let centimeters = MeasureInput.heightCm(height) { height = "\(centimeters)" }
        case .weight:
            if let last = weight.last, !last.isNumber { weight.removeLast() }
        case .age, .sex:
            break
        }
    }

    private func isEmpty(_ field: Field) -> Bool {
        switch field {
        case .age: age.isEmpty
        case .height: height.isEmpty
        case .weight: weight.isEmpty
        case .sex: sex == nil
        }
    }

    private func isAccepted(_ field: Field) -> Bool {
        switch field {
        case .age: MeasureInput.age(age) != nil
        case .height: MeasureInput.heightCm(height) != nil
        case .weight: MeasureInput.weightTenths(weight) != nil
        case .sex: sex != nil
        }
    }
}
