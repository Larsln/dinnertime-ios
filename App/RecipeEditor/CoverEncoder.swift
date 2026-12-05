import UIKit

/// Prepares a picked photo for the upload as cover image.
enum CoverEncoder {
    private static let maximumLength: CGFloat = 2000
    private static let quality: CGFloat = 0.85

    /// Converts image data of any format the system reads into a JPEG whose longer side is at most 2000 points.
    ///
    /// Returns `nil` when the data is not an image.
    static func jpeg(from data: Data) -> Data? {
        UIImage(data: data).flatMap(jpeg(from:))
    }

    /// Converts an image into an upright JPEG whose longer side is at most 2000 points.
    static func jpeg(from image: UIImage) -> Data? {
        let longest = max(image.size.width, image.size.height)
        guard longest > maximumLength || image.imageOrientation != .up else {
            return image.jpegData(compressionQuality: quality)
        }
        let factor = min(1, maximumLength / longest)
        let size = CGSize(width: image.size.width * factor, height: image.size.height * factor)
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let scaled = UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
        return scaled.jpegData(compressionQuality: quality)
    }
}
