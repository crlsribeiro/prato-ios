import Foundation
import Testing
@testable import Prato

/// Only a small thumbnail is kept (D11, RN19) and the meal day comes from the photo date (D12, RN16).
@Suite("Thumbnail maker")
struct ThumbnailMakerTests {
    private let saoPaulo = TimeZone(identifier: "America/Sao_Paulo") ?? .gmt

    @Test("A large photo becomes a JPEG of 256 px on the longest side, same aspect ratio")
    func largePhotoShrinks() async throws {
        let photo = try JPEGFixture.make(width: 4032, height: 3024)

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        let thumbnail = try #require(result.thumbnailJPEG)
        #expect(JPEGFixture.pixelSize(of: thumbnail) == .init(width: 256, height: 192))
        #expect(thumbnail.count < photo.count)
    }

    @Test("A portrait photo is limited by its height")
    func portraitPhoto() async throws {
        let photo = try JPEGFixture.make(width: 1500, height: 2000)

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        let thumbnail = try #require(result.thumbnailJPEG)
        #expect(JPEGFixture.pixelSize(of: thumbnail) == .init(width: 192, height: 256))
    }

    @Test("The thumbnail keeps no photo metadata")
    func thumbnailDropsMetadata() async throws {
        let photo = try JPEGFixture.make(width: 800, height: 600, dateTimeOriginal: "2026:12:04 12:47:00")

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        let thumbnail = try #require(result.thumbnailJPEG)
        #expect(JPEGFixture.exifDateTimeOriginal(of: thumbnail) == nil)
    }

    @Test("DateTimeOriginal without offset is read in the local time zone")
    func readsLocalDate() async throws {
        let photo = try JPEGFixture.make(width: 800, height: 600, dateTimeOriginal: "2026:12:04 12:47:00")

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        // 12:47 in São Paulo (UTC-3) is 15:47 UTC.
        #expect(result.takenAt == utc(day: 4, hour: 15, minute: 47))
    }

    @Test("OffsetTimeOriginal wins over the local time zone")
    func readsOffset() async throws {
        let photo = try JPEGFixture.make(
            width: 800,
            height: 600,
            dateTimeOriginal: "2026:12:04 12:47:00",
            offsetTimeOriginal: "+01:00"
        )

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        #expect(result.takenAt == utc(day: 4, hour: 11, minute: 47))
    }

    @Test("A photo without EXIF date has no taken date")
    func noExifDate() async throws {
        let photo = try JPEGFixture.make(width: 800, height: 600)

        let result = await ThumbnailMaker.make(from: photo, timeZone: saoPaulo)

        #expect(result.takenAt == nil)
        #expect(result.thumbnailJPEG != nil)
    }

    @Test("Data that is not an image gives no thumbnail and no date")
    func notAnImage() async {
        let result = await ThumbnailMaker.make(from: Data("not a photo".utf8), timeZone: saoPaulo)

        #expect(result == ProcessedPhoto(thumbnailJPEG: nil, takenAt: nil))
    }

    @Test("Malformed EXIF dates are ignored", arguments: ["", "2026-12-04 12:47:00", "0000:00:00 00:00:00"])
    func malformedDate(text: String) {
        #expect(ThumbnailMaker.exifDate(original: text, offset: nil, timeZone: saoPaulo) == nil)
    }

    private func utc(day: Int, hour: Int, minute: Int) -> Date? {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = .gmt
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: minute))
    }
}
