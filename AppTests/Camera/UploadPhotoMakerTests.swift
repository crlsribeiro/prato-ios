import Core
import Foundation
import ImageIO
import Testing
@testable import Prato

/// The photo that leaves the iPhone: small and without place, date or device (so-a-foto).
@Suite("Upload photo maker")
struct UploadPhotoMakerTests {
    @Test("A camera photo is limited to 1,024 px on the longest side", arguments: [
        (4032, 3024, 1024, 768), (3024, 4032, 768, 1024), (800, 600, 800, 600)
    ])
    func size(width: Int, height: Int, expectedWidth: Int, expectedHeight: Int) async throws {
        let photo = try JPEGFixture.make(width: width, height: height)

        let upload = try #require(await UploadPhotoMaker.make(from: photo))

        #expect(JPEGFixture.pixelSize(of: upload.jpeg) == .init(width: expectedWidth, height: expectedHeight))
        #expect(upload.jpeg.starts(with: [0xFF, 0xD8, 0xFF]))
    }

    @Test("The place, the date and the device of the photo do not leave the iPhone")
    func noMetadata() async throws {
        let photo = try JPEGFixture.make(
            width: 2000,
            height: 1500,
            dateTimeOriginal: "2026:12:04 12:47:00",
            offsetTimeOriginal: "-05:00",
            withPlaceAndDevice: true
        )
        // The original really has what must disappear.
        let original = try #require(JPEGFixture.imageProperties(of: photo))
        #expect(original[kCGImagePropertyGPSDictionary] != nil)
        #expect(photo.range(of: Data("TestPhone".utf8)) != nil)
        #expect(photo.range(of: Data("2026:12:04".utf8)) != nil)

        let upload = try #require(await UploadPhotoMaker.make(from: photo))

        let properties = try #require(JPEGFixture.imageProperties(of: upload.jpeg))
        #expect(properties[kCGImagePropertyGPSDictionary] == nil)
        #expect(JPEGFixture.exifDateTimeOriginal(of: upload.jpeg) == nil)
        let tiff = properties[kCGImagePropertyTIFFDictionary] as? [CFString: Any]
        for entry in [kCGImagePropertyTIFFMake, kCGImagePropertyTIFFModel, kCGImagePropertyTIFFDateTime] {
            #expect(tiff?[entry] == nil)
        }
        for text in ["TestMaker", "TestPhone", "2026:12:04", "-05:00"] {
            #expect(upload.jpeg.range(of: Data(text.utf8)) == nil, "\(text)")
        }
    }

    @Test("Data that is not an image gives no photo")
    func notAnImage() async {
        #expect(await UploadPhotoMaker.make(from: Data("not a photo".utf8)) == nil)
    }
}
