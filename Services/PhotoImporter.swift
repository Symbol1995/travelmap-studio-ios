import Foundation
import ImageIO
import UniformTypeIdentifiers
import PhotosUI
import SwiftUI
import UIKit

enum ImportError: LocalizedError {
    case unavailable, invalidPhoto
    var errorDescription: String? {
        switch self {
        case .unavailable: String(localized: "The selected photo could not be loaded.")
        case .invalidPhoto: String(localized: "This image could not be decoded.")
        }
    }
}

enum PhotoImporter {
    static func importPhoto(_ item: PhotosPickerItem) async throws -> Stop {
        guard let data = try await item.loadTransferable(type: Data.self) else { throw ImportError.unavailable }
        try Task.checkCancellation()
        let identifier = item.itemIdentifier
        return try await Task.detached(priority: .userInitiated) {
            try importData(data, identifier: identifier)
        }.value
    }

    static func importData(_ data: Data, identifier: String?) throws -> Stop {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { throw ImportError.invalidPhoto }
        let props = CGImageSourceCopyPropertiesAtIndex(source, 0, nil) as? [String: Any] ?? [:]
        let gps = props[kCGImagePropertyGPSDictionary as String] as? [String: Any]
        let exif = props[kCGImagePropertyExifDictionary as String] as? [String: Any]
        var point: GeoPoint?
        if let latitude = gps?[kCGImagePropertyGPSLatitude as String] as? NSNumber,
           let longitude = gps?[kCGImagePropertyGPSLongitude as String] as? NSNumber {
            let latRef = (gps?[kCGImagePropertyGPSLatitudeRef as String] as? String ?? "").uppercased()
            let lonRef = (gps?[kCGImagePropertyGPSLongitudeRef as String] as? String ?? "").uppercased()
            let lat = latRef == "S" ? -abs(latitude.doubleValue) : latitude.doubleValue
            let lon = lonRef == "W" ? -abs(longitude.doubleValue) : longitude.doubleValue
            let candidate = GeoPoint(latitude: lat, longitude: lon)
            if candidate.isValid { point = candidate }
        }
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone.current
        formatter.dateFormat = "yyyy:MM:dd HH:mm:ss"
        let date = (exif?[kCGImagePropertyExifDateTimeOriginal as String] as? String).flatMap { formatter.date(from: $0) }
        let options: [CFString: Any] = [kCGImageSourceCreateThumbnailFromImageAlways: true,
                                       kCGImageSourceThumbnailMaxPixelSize: 900,
                                       kCGImageSourceCreateThumbnailWithTransform: true]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary),
              let jpeg = UIImage(cgImage: image).jpegData(compressionQuality: 0.88) else {
            throw ImportError.invalidPhoto
        }
        let filename = UUID().uuidString + ".jpg"
        let url = try StudioFiles.photos().appendingPathComponent(filename)
        // Re-encoded pixel data only; source EXIF is not copied into the JPEG.
        try jpeg.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
        let name = point.flatMap(City.nearby)?.name ?? String(localized: "Photo stop")
        return Stop(name: name, point: point, date: date, imageFile: filename, imageIdentifier: identifier)
    }
}
