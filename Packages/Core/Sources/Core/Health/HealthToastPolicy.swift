/// What the save toast says about Apple Health (RN9, RN11, RN18). Pure, tested on Linux (H10).
public struct HealthToastPolicy: Equatable, Sendable {
    /// Text of the toast when the meal is confirmed.
    public enum Detail: Equatable, Sendable {
        /// "Refeição salva."
        case none
        /// "Refeição salva no Prato." + "O Apple Saúde está desligado para o Prato." + "Ajustes".
        case healthOff
        /// "Refeição salva no Prato." with no second line: the user has just said no in the sheet.
        case localOnly
    }

    /// What the toast shows after the write.
    public enum Outcome: Equatable, Sendable {
        case silent
        /// Heart + "No Apple Saúde".
        case inHealth
        /// "Não consegui gravar no Apple Saúde agora; tento de novo depois."
        case writeFailed
    }

    /// "No Apple Saúde" is shown only this many times (RN9).
    public static let maxConfirmations = 3

    public var confirmationsShown: Int
    public var healthOffShownThisSession: Bool
    public var writeFailureShownThisSession: Bool
    /// The user denied in the system sheet for this very meal.
    public var justDenied: Bool

    public init(
        confirmationsShown: Int,
        healthOffShownThisSession: Bool,
        writeFailureShownThisSession: Bool,
        justDenied: Bool
    ) {
        self.confirmationsShown = confirmationsShown
        self.healthOffShownThisSession = healthOffShownThisSession
        self.writeFailureShownThisSession = writeFailureShownThisSession
        self.justDenied = justDenied
    }

    /// Denied: warn once per session, but never right after the user said no (design, gap 2).
    /// Unavailable, authorized or not determined: nothing about Apple Health.
    public func detailOnSave(access: HealthAccess) -> Detail {
        guard access == .denied else { return .none }
        if justDenied { return .localOnly }
        return healthOffShownThisSession ? .none : .healthOff
    }

    public func outcome(writeSucceeded: Bool) -> Outcome {
        if writeSucceeded {
            return confirmationsShown < Self.maxConfirmations ? .inHealth : .silent
        }
        return writeFailureShownThisSession ? .silent : .writeFailed
    }
}
