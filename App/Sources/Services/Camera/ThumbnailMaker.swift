import Foundation
import ImageIO
import UniformTypeIdentifiers

/// What is kept from a photo: a small thumbnail and the date it was taken.
struct ProcessedPhoto: Equatable, Sendable {
    /// JPEG with at most 256 px on the longest side and no metadata.
    let thumbnailJPEG: Data?
    /// EXIF `DateTimeOriginal`, or `nil` when the photo has none.
    let takenAt: Date?
}

/// Makes the thumbnail and reads the photo date with ImageIO, off the main actor.
/// The original photo is never stored (D11, RN19).
enum ThumbnailMaker {
    static let maxPixelSize = 256
    static let jpegQuality = 0.7

    static func make(from imageData: Data, timeZone: TimeZone = .current) async -> ProcessedPhoto {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil),
              CGImageSourceGetCount(source) > 0
        else { return ProcessedPhoto(thumbnailJPEG: nil, takenAt: nil) }
        return ProcessedPhoto(
            thumbnailJPEG: jpeg(from: source, maxPixelSize: maxPixelSize, quality: jpegQuality),
            takenAt: takenAt(from: source, timeZone: timeZone)
        )
    }

    /// "2026:12:04 12:47:00" plus an optional offset ("-03:00"). Without offset, `timeZone` is used.
    static func exifDate(original: String, offset: String?, timeZone: TimeZone) -> Date? {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.isLenient = false
        if let offset {
            formatter.dateFormat = "yyyy:MM:dd HH:mm:ssxxx"
            if let date = formatter.date(from: original + offset) { return date }
        }
        formatter.timeZone = timeZone
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        return formatter.date(from: original)
    }

    /// Draws the photo again, turned the right way up. Only the pixels are copied, never the metadata.
    static func jpeg(from source: CGImageSource, maxPixelSize: Int, quality: Double) -> Data? {
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }

        let data = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
        else { return nil }
        let properties: [CFString: Any] = [kCGImageDestinationLossyCompressionQuality: quality]
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        guard CGImageDestinationFinalize(destination) else { return nil }
        return data as Data
    }

    private static func takenAt(from source: CGImageSource, timeZone: TimeZone) -> Date? {
        let properties = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
        let exif = properties?[kCGImagePropertyExifDictionary] as? [CFString: Any]
        guard let original = exif?[kCGImagePropertyExifDateTimeOriginal] as? String else { return nil }
        let offset = exif?[kCGImagePropertyExifOffsetTimeOriginal] as? String
        return exifDate(original: original, offset: offset, timeZone: timeZone)
    }
}
