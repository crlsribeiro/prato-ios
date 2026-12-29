/// The answers behind a goal. They only exist on this iPhone (RN35).
public struct GoalAnswers: Equatable, Codable, Sendable {
    public let objective: GoalObjective
    /// With the age as it was answered. For the age of a given day, use `body(on:)`.
    public let body: BodyMeasures
    public let activity: ActivityLevel
    public let ageAnsweredOn: LocalDay
    public let weightAnsweredOn: LocalDay

    /// - Parameters:
    ///   - body: with the age of `today`, as the form shows it.
    ///   - previous: the answers being changed. When the age is still the same, its date is kept:
    ///     otherwise each change would delay the next birthday (RN37).
    public init(
        objective: GoalObjective,
        body: BodyMeasures,
        activity: ActivityLevel,
        after previous: Self?,
        on today: LocalDay
    ) {
        var body = body
        var ageAnsweredOn = today
        if let previous, previous.body(on: today).age == body.age {
            body.age = previous.body.age
            ageAnsweredOn = previous.ageAnsweredOn
        }
        self.objective = objective
        self.body = body
        self.activity = activity
        self.ageAnsweredOn = ageAnsweredOn
        weightAnsweredOn = today
    }

    /// The measures with the age of that day: one more year every 12 months (RN37).
    public func body(on day: LocalDay) -> BodyMeasures {
        var current = body
        current.age += day.fullYears(since: ageAnsweredOn)
        return current
    }
}

/// The goal from a day on. Past days keep the goal they had, without the measures behind it (RN24).
public struct GoalPeriod: Equatable, Codable, Sendable {
    public let from: LocalDay
    public let kcal: Int?
    public let waterMl: Int?

    public init(from: LocalDay, kcal: Int?, waterMl: Int?) {
        self.from = from
        self.kcal = kcal
        self.waterMl = waterMl
    }
}

/// Everything kept about the questionnaire. No record at all means nothing was decided yet.
public struct GoalRecord: Equatable, Codable, Sendable {
    /// Only `answered` has somewhere to keep measures.
    public enum Status: Equatable, Codable, Sendable {
        /// Also after deleting the answers.
        case skipped
        /// Only follows what is eaten.
        case tracking
        /// Under 18 or a health answer: never which one.
        case withheld
        case answered(GoalAnswers)
    }

    public static let currentVersion = 1

    /// What stays after deleting the answers: the questionnaire does not come back by itself.
    public static let erased = Self(status: .skipped, consentedOn: nil, periods: [])

    public let version: Int
    public let status: Status
    /// `nil` when the consent was not given or was withdrawn.
    public let consentedOn: LocalDay?
    /// From the oldest to the newest.
    public let periods: [GoalPeriod]

    private init(status: Status, consentedOn: LocalDay?, periods: [GoalPeriod]) {
        version = Self.currentVersion
        self.status = status
        self.consentedOn = consentedOn
        self.periods = periods
    }

    /// A new decision, valid from `today` on. The periods that already started stay as they were.
    public static func saving(
        _ status: Status,
        consentedOn: LocalDay?,
        after previous: Self?,
        on today: LocalDay
    ) -> Self {
        let status = keepable(status, on: today)
        let past = (previous?.periods ?? []).filter { $0.from < today }
        return Self(status: status, consentedOn: consentedOn, periods: past + [period(for: status, from: today)])
    }

    /// The goal of a day. Today always uses the last period, even if it starts tomorrow: that happens
    /// when the person travels to a time zone where it is still the day before.
    public func period(on day: LocalDay, today: LocalDay) -> GoalPeriod? {
        day >= today ? periods.last : periods.last { $0.from <= day }
    }

    /// The record with the goal of `today`, or `nil` when nothing changed. The age is what moves it.
    public func refreshed(on today: LocalDay) -> Self? {
        guard case .answered = status else { return nil }
        let current = Self.period(for: status, from: today)
        if let last = periods.last {
            let isSame = last.kcal == current.kcal && last.waterMl == current.waterMl
            // Before the last period, the clock or the time zone went back: the goal stays.
            guard !isSame, today >= last.from else { return nil }
        }
        return Self.saving(status, consentedOn: consentedOn, after: self, on: today)
    }

    /// Under 18 no measure is kept (RN9), whatever the screen sends.
    private static func keepable(_ status: Status, on today: LocalDay) -> Status {
        guard case let .answered(answers) = status else { return status }
        return answers.body(on: today).age < GoalRules.adultAge ? .withheld : status
    }

    private static func period(for status: Status, from day: LocalDay) -> GoalPeriod {
        guard case let .answered(answers) = status else { return GoalPeriod(from: day, kcal: nil, waterMl: nil) }
        let result = GoalCalculator.result(
            objective: answers.objective,
            body: answers.body(on: day),
            activity: answers.activity
        )
        return GoalPeriod(from: day, kcal: result.calories?.goal, waterMl: result.water?.milliliters)
    }
}

public extension GoalRecord {
    /// The version comes first: a file from a newer app is an error, not a half-read record.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        guard try container.decode(Int.self, forKey: .version) == Self.currentVersion else {
            throw DecodingError.dataCorruptedError(
                forKey: .version, in: container, debugDescription: "Unknown version"
            )
        }
        try self.init(
            status: container.decode(Status.self, forKey: .status),
            consentedOn: container.decodeIfPresent(LocalDay.self, forKey: .consentedOn),
            periods: container.decode([GoalPeriod].self, forKey: .periods)
        )
    }
}
