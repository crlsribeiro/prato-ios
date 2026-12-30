import CoreGraphics
import Foundation
import ImageIO
import Testing
import UniformTypeIdentifiers

/// Builds small JPEG files in memory, with or without EXIF dates, so no binary fixture is committed.
enum JPEGFixture {
    struct PixelSize: Equatable {
        let width: Int
        let height: Int
    }

    static func make(
        width: Int,
        height: Int,
        dateTimeOriginal: String? = nil,
        offsetTimeOriginal: String? = nil,
        withPlaceAndDevice: Bool = false
    ) throws -> Data {
        let context = try #require(CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(),
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ))
        context.setFillColor(CGColor(red: 0.61, green: 0.88, blue: 0.36, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        let image = try #require(context.makeImage())

        var exif: [CFString: Any] = [:]
        exif[kCGImagePropertyExifDateTimeOriginal] = dateTimeOriginal
        exif[kCGImagePropertyExifOffsetTimeOriginal] = offsetTimeOriginal
        var properties: [CFString: Any] = exif.isEmpty ? [:] : [kCGImagePropertyExifDictionary: exif]
        if withPlaceAndDevice {
            properties[kCGImagePropertyGPSDictionary] = [
                kCGImagePropertyGPSLatitude: 40.7484, kCGImagePropertyGPSLatitudeRef: "N",
                kCGImagePropertyGPSLongitude: 73.9857, kCGImagePropertyGPSLongitudeRef: "W"
            ] as [CFString: Any]
            properties[kCGImagePropertyTIFFDictionary] = [
                kCGImagePropertyTIFFMake: "TestMaker", kCGImagePropertyTIFFModel: "TestPhone",
                kCGImagePropertyTIFFDateTime: "2026:12:04 12:47:00"
            ] as [CFString: Any]
        }

        let data = NSMutableData()
        let destination = try #require(
            CGImageDestinationCreateWithData(data, UTType.jpeg.identifier as CFString, 1, nil)
        )
        CGImageDestinationAddImage(destination, image, properties as CFDictionary)
        try #require(CGImageDestinationFinalize(destination))
        return data as Data
    }

    static func pixelSize(of data: Data) -> PixelSize? {
        guard let properties = imageProperties(of: data),
              let width = properties[kCGImagePropertyPixelWidth] as? Int,
              let height = properties[kCGImagePropertyPixelHeight] as? Int
        else { return nil }
        return PixelSize(width: width, height: height)
    }

    static func exifDateTimeOriginal(of data: Data) -> String? {
        let exif = imageProperties(of: data)?[kCGImagePropertyExifDictionary] as? [CFString: Any]
        return exif?[kCGImagePropertyExifDateTimeOriginal] as? String
    }

    static func imageProperties(of data: Data) -> [CFString: Any]? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        return CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [CFString: Any]
    }
}
