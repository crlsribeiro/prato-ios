import Core
import Foundation
import Testing
@testable import Prato

/// The "Mandei suas N refeições…" card (slice 2c): what it shows and the Portuguese texts.
@MainActor
@Suite("Health backfill banner")
struct HealthBackfillBannerTests {
    private let rig = HealthTestRig()

    @Test("Up to 5 thumbnails; with more meals the fifth one shows +N")
    func thumbnails() throws {
        let seven = try notice(count: 7)
        let five = try notice(count: 5)

        #expect(HealthBackfillBannerModel(notice: seven).thumbnails.count == 5)
        #expect(HealthBackfillBannerModel(notice: seven).overflow == 3)
        #expect(HealthBackfillBannerModel(notice: five).thumbnails.count == 5)
        #expect(HealthBackfillBannerModel(notice: five).overflow == nil)
        #expect(HealthBackfillBannerModel(notice: try notice(count: 1)).thumbnails.count == 1)
    }

    @Test("Thumbnails keep each meal photo, newest first")
    func thumbnailPhotos() throws {
        let photo = Data([0xFF, 0xD8])
        let meal = try rig.skippedMeal(daysAgo: 1, thumbnail: photo)
        let model = HealthBackfillBannerModel(notice: HealthBackfillNotice(meals: [meal]))

        #expect(model.thumbnails.map(\.id) == [meal.id])
        #expect(model.thumbnails.first?.jpeg == photo)
    }

    @Test("The number rolls with each thumbnail that enters the heart and ends at N", arguments: [
        (0, 1), (1, 1), (2, 2), (4, 4), (5, 7)
    ])
    func rollingNumber(absorbed: Int, shown: Int) throws {
        let model = HealthBackfillBannerModel(notice: try notice(count: 7))

        #expect(model.shownCount(absorbed: absorbed) == shown)
    }

    @Test("With one meal the number never rolls")
    func singleMeal() throws {
        let model = HealthBackfillBannerModel(notice: try notice(count: 1))

        #expect(model.shownCount(absorbed: 0) == 1)
        #expect(model.shownCount(absorbed: 1) == 1)
    }

    @Test("Closes by itself after 6 s, except with VoiceOver (closes with OK)")
    func autoDismiss() {
        #expect(HealthBackfillBannerModel.autoDismissDelay == .seconds(6))
        #expect(HealthBackfillBannerModel.autoDismisses(voiceOver: false))
        #expect(!HealthBackfillBannerModel.autoDismisses(voiceOver: true))
    }

    @Test("Portuguese texts follow the design, singular and plural", arguments: [
        ("health.backfill.title %lld", 1, "Mandei sua refeição desta semana para o Apple Saúde."),
        ("health.backfill.title %lld", 5, "Mandei suas 5 refeições desta semana para o Apple Saúde."),
        ("health.backfill.a11y %lld", 1, "Mandei sua refeição desta semana para o Apple Saúde, com o horário da foto."),
        (
            "health.backfill.a11y %lld", 5,
            "Mandei suas 5 refeições desta semana para o Apple Saúde, com o horário de cada foto."
        )
    ])
    func portugueseText(key: String, count: Int, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))
        let format = bundle.localizedString(forKey: key, value: nil, table: "Localizable")

        #expect(String(format: format, locale: Locale(identifier: "pt_BR"), count) == expected)
    }

    @Test("The second line has no number: one key for one meal, another for more (Xcode plural rule)", arguments: [
        (1, "health.backfill.body.one", "Com o horário da foto."),
        (5, "health.backfill.body.many", "Com o horário de cada foto.")
    ])
    func bodyText(count: Int, key: String, expected: String) throws {
        let path = try #require(Bundle.main.path(forResource: "pt-BR", ofType: "lproj"))
        let bundle = try #require(Bundle(path: path))

        #expect(HealthBackfillBannerModel(notice: try notice(count: count)).bodyKey == key)
        #expect(bundle.localizedString(forKey: key, value: nil, table: "Localizable") == expected)
    }

    private func notice(count: Int) throws -> HealthBackfillNotice {
        let meals = try (0..<count).map { try rig.skippedMeal(daysAgo: Double($0) / 2) }
        return HealthBackfillNotice(meals: meals)
    }
}
