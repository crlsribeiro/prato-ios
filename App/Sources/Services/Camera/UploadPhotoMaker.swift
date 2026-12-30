import Core
import Foundation
import ImageIO

/// Makes the photo that goes to the analysis service, off the main actor. It stays in memory only.
enum UploadPhotoMaker {
    /// `nil` when the data is not an image.
    static func make(from imageData: Data) async -> UploadPhoto? {
        guard let source = CGImageSourceCreateWithData(imageData as CFData, nil) else { return nil }
        return ThumbnailMaker.jpeg(
            from: source,
            maxPixelSize: UploadPhoto.maxPixelSize,
            quality: UploadPhoto.jpegQuality
        ).map(UploadPhoto.init)
    }
}
