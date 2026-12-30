import Core
import Foundation

/// What the camera hands to the plate screen. The original photo is already gone (D11).
struct PlatePhoto: Equatable, Sendable {
    /// Small JPEG (256 px) shown on the plate screen and in the day list.
    let thumbnailJPEG: Data?
    /// Decides the day of the meal (RN16): EXIF date for library photos, capture time for the camera.
    let takenAt: Date
    /// The one that may be sent for analysis, and that the photo screen shows large. Only in memory.
    var upload: UploadPhoto?
}
