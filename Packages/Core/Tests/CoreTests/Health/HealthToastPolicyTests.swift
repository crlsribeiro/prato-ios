import Testing
@testable import Core

/// Truth table for the second line of the save toast (RN18 + "just denied" from the design).
private struct DetailRow: Sendable {
    let access: HealthAccess
    let healthOffShown: Bool
    let justDenied: Bool
    let expected: HealthToastPolicy.Detail
}

private let all = Set(HealthNutrient.allCases)

private let detailTable: [DetailRow] = [
    // Denied, first meal of the session: second line + "Ajustes".
    DetailRow(access: .denied, healthOffShown: false, justDenied: false, expected: .healthOff),
    // Denied, already warned in this session: normal toast.
    DetailRow(access: .denied, healthOffShown: true, justDenied: false, expected: .none),
    // Denied just now in the sheet: no reminder of what the user just chose.
    DetailRow(access: .denied, healthOffShown: false, justDenied: true, expected: .localOnly),
    DetailRow(access: .denied, healthOffShown: true, justDenied: true, expected: .localOnly),
    // Unavailable: never a word about Apple Health (RN6).
    DetailRow(access: .unavailable, healthOffShown: false, justDenied: false, expected: .none),
    DetailRow(access: .unavailable, healthOffShown: true, justDenied: false, expected: .none),
    // Authorized (all or part) and not determined: normal toast.
    DetailRow(access: .authorized(all), healthOffShown: false, justDenied: false, expected: .none),
    DetailRow(access: .authorized([.energy]), healthOffShown: false, justDenied: false, expected: .none),
    DetailRow(access: .notDetermined, healthOffShown: false, justDenied: false, expected: .none)
]

@Suite("HealthToastPolicy (RN9, RN11, RN18)")
struct HealthToastPolicyTests {
    @Test("Second line of the save toast", arguments: detailTable)
    fileprivate func detailOnSave(row: DetailRow) {
        let policy = HealthToastPolicy(
            confirmationsShown: 0,
            healthOffShownThisSession: row.healthOffShown,
            writeFailureShownThisSession: false,
            justDenied: row.justDenied
        )

        #expect(policy.detailOnSave(access: row.access) == row.expected)
    }

    @Test(
        "Permissão negada não bloqueia: first meal of the session shows Health off",
        .tags(.acceptance)
    )
    func deniedFirstOfSession() {
        let policy = HealthToastPolicy(
            confirmationsShown: 0, healthOffShownThisSession: false, writeFailureShownThisSession: false,
            justDenied: false
        )

        #expect(policy.detailOnSave(access: .denied) == .healthOff)
    }

    @Test(
        "Segundo salvamento negado na mesma sessão: normal toast",
        .tags(.acceptance)
    )
    func deniedSecondOfSession() {
        let policy = HealthToastPolicy(
            confirmationsShown: 0, healthOffShownThisSession: true, writeFailureShownThisSession: false,
            justDenied: false
        )

        #expect(policy.detailOnSave(access: .denied) == .none)
    }

    @Test("A successful write shows the heart only the first 3 times (RN9)", arguments: [
        (0, HealthToastPolicy.Outcome.inHealth),
        (1, .inHealth),
        (2, .inHealth),
        (3, .silent),
        (10, .silent)
    ])
    func successOutcome(shown: Int, expected: HealthToastPolicy.Outcome) {
        let policy = HealthToastPolicy(
            confirmationsShown: shown, healthOffShownThisSession: false, writeFailureShownThisSession: false,
            justDenied: false
        )

        #expect(policy.outcome(writeSucceeded: true) == expected)
    }

    @Test("Gravações seguintes são silenciosas: the fourth write shows nothing", .tags(.acceptance))
    func fourthWriteIsSilent() {
        let policy = HealthToastPolicy(
            confirmationsShown: HealthToastPolicy.maxConfirmations, healthOffShownThisSession: false,
            writeFailureShownThisSession: false, justDenied: false
        )

        #expect(policy.outcome(writeSucceeded: true) == .silent)
    }

    @Test("A failed write is shown once per session (RN11)", arguments: [
        (false, HealthToastPolicy.Outcome.writeFailed),
        (true, .silent)
    ])
    func failureOutcome(alreadyShown: Bool, expected: HealthToastPolicy.Outcome) {
        let policy = HealthToastPolicy(
            confirmationsShown: 0, healthOffShownThisSession: false, writeFailureShownThisSession: alreadyShown,
            justDenied: false
        )

        #expect(policy.outcome(writeSucceeded: false) == expected)
    }
}
