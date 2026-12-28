import Foundation
import CoreGraphics

struct GeoPoint: Codable, Equatable, Sendable {
    var latitude: Double
    var longitude: Double

    var isValid: Bool {
        latitude.isFinite && longitude.isFinite &&
        (-90...90).contains(latitude) && (-180...180).contains(longitude)
    }
    func roundedForSharing() -> GeoPoint {
        .init(latitude: (latitude * 10).rounded() / 10,
              longitude: (longitude * 10).rounded() / 10)
    }
    func distance(to other: GeoPoint) -> Double {
        let radians = Double.pi / 180
        let a = latitude * radians
        let b = other.latitude * radians
        let dLat = (other.latitude - latitude) * radians
        let dLon = (other.longitude - longitude) * radians
        let h = pow(sin(dLat / 2), 2) + cos(a) * cos(b) * pow(sin(dLon / 2), 2)
        return 2 * 6371.0088 * asin(sqrt(max(0, min(1, h))))
    }
}

struct Stop: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var name: String
    var point: GeoPoint?
    var date: Date?
    var imageFile: String?
    var imageIdentifier: String? = nil
}

enum StudioTheme: String, Codable, CaseIterable, Identifiable, Sendable {
    case midnight, postcard, sunset
    var id: String { rawValue }
    var title: String {
        switch self {
        case .midnight: String(localized: "Midnight")
        case .postcard: String(localized: "Postcard")
        case .sunset: String(localized: "Sunset")
        }
    }
    var isProOnly: Bool {
        self != .midnight
    }
}

enum StudioFormat: String, Codable, CaseIterable, Identifiable, Sendable {
    case vertical, landscape, square
    var id: String { rawValue }
    var title: String {
        switch self {
        case .vertical: String(localized: "Reel · 9:16")
        case .landscape: String(localized: "Wide · 16:9")
        case .square: String(localized: "Square · 1:1")
        }
    }
    var size: CGSize {
        switch self {
        case .vertical: CGSize(width: 1080, height: 1920)
        case .landscape: CGSize(width: 1920, height: 1080)
        case .square: CGSize(width: 1080, height: 1080)
        }
    }
    var isProOnly: Bool {
        self != .vertical
    }
}

struct Trip: Codable, Identifiable, Equatable, Sendable {
    var id = UUID()
    var title: String
    var stops: [Stop] = []
    var theme: StudioTheme = .midnight
    var format: StudioFormat = .vertical
    var duration: Int = 15
    var coarseEndpoints = true
    var created = Date()

    var mappedStops: [Stop] {
        var filtered = stops.filter { $0.point?.isValid == true }
        if coarseEndpoints, !filtered.isEmpty {
            filtered[0].point = filtered[0].point?.roundedForSharing()
            if filtered.count > 1 {
                let last = filtered.count - 1
                filtered[last].point = filtered[last].point?.roundedForSharing()
            }
        }
        return filtered
    }
    var distanceKM: Double {
        let points = mappedStops.compactMap(\.point)
        return zip(points, points.dropFirst()).reduce(0) { $0 + $1.0.distance(to: $1.1) }
    }
    static func isProDuration(_ seconds: Int) -> Bool {
        seconds > 15
    }
    static var demo: Trip {
        Trip(title: "Europe · Summer Escape", stops: [
            Stop(name: "Paris", point: .init(latitude: 48.8566, longitude: 2.3522)),
            Stop(name: "Lyon", point: .init(latitude: 45.7640, longitude: 4.8357)),
            Stop(name: "Milan", point: .init(latitude: 45.4642, longitude: 9.1900)),
            Stop(name: "Venice", point: .init(latitude: 45.4408, longitude: 12.3155))
        ], coarseEndpoints: false)
    }
}

enum RouteMath {
    static func unwrapped(_ longitudes: [Double]) -> [Double] {
        guard let first = longitudes.first else { return [] }
        var result = [first]
        for longitude in longitudes.dropFirst() {
            let previous = result[result.count - 1]
            let adjusted = longitude + 360 * ((previous - longitude) / 360).rounded()
            result.append(adjusted)
        }
        return result
    }
    static func progress(_ raw: Double, count: Int) -> (Int, Double) {
        guard count > 1 else { return (0, 0) }
        let p = min(1, max(0, raw)) * Double(count - 1)
        let i = min(count - 2, Int(p))
        return (i, p - Double(i))
    }
}
