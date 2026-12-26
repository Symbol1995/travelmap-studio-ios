import Foundation

struct WorldCountry: Codable, Sendable {
    let name: String
    let code: String
    let rings: [[[Double]]]
}

enum OfflineWorld {
    static let countries: [WorldCountry] = {
        guard let url = Bundle.main.url(forResource: "world", withExtension: "json"),
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([WorldCountry].self, from: data)) ?? []
    }()

    static func country(at point: GeoPoint) -> WorldCountry? {
        countries.first { country in
            country.rings.contains { ring in
                guard ring.count > 3 else { return false }
                let x = point.longitude, y = point.latitude
                var inside = false
                for i in ring.indices {
                    let j = (i + 1) % ring.count
                    let a = ring[i], b = ring[j]
                    guard a.count >= 2, b.count >= 2 else { continue }
                    if (a[1] > y) != (b[1] > y) &&
                        x < (b[0] - a[0]) * (y - a[1]) / (b[1] - a[1]) + a[0] {
                        inside.toggle()
                    }
                }
                return inside
            }
        }
    }
    static func flag(for code: String) -> String {
        let u = code.uppercased().unicodeScalars
        guard u.count == 2, u.allSatisfy({ (65...90).contains($0.value) }) else { return "" }
        return u.compactMap { UnicodeScalar(127397 + $0.value) }.map(String.init).joined()
    }
}

struct City: Identifiable {
    let name: String
    let country: String
    let point: GeoPoint
    var id: String { name + country }
    static let examples: [City] = [
        .init(name: "Paris", country: "France", point: .init(latitude: 48.8566, longitude: 2.3522)),
        .init(name: "Berlin", country: "Germany", point: .init(latitude: 52.52, longitude: 13.405)),
        .init(name: "Munich", country: "Germany", point: .init(latitude: 48.1374, longitude: 11.5755)),
        .init(name: "Hamburg", country: "Germany", point: .init(latitude: 53.5511, longitude: 9.9937)),
        .init(name: "Amsterdam", country: "Netherlands", point: .init(latitude: 52.3676, longitude: 4.9041)),
        .init(name: "London", country: "United Kingdom", point: .init(latitude: 51.5072, longitude: -0.1276)),
        .init(name: "Rome", country: "Italy", point: .init(latitude: 41.9028, longitude: 12.4964)),
        .init(name: "Barcelona", country: "Spain", point: .init(latitude: 41.3874, longitude: 2.1686)),
        .init(name: "Madrid", country: "Spain", point: .init(latitude: 40.4168, longitude: -3.7038)),
        .init(name: "Lisbon", country: "Portugal", point: .init(latitude: 38.7223, longitude: -9.1393)),
        .init(name: "Marrakech", country: "Morocco", point: .init(latitude: 31.6295, longitude: -7.9811)),
        .init(name: "Casablanca", country: "Morocco", point: .init(latitude: 33.5731, longitude: -7.5898)),
        .init(name: "Rabat", country: "Morocco", point: .init(latitude: 34.0209, longitude: -6.8416)),
        .init(name: "Tangier", country: "Morocco", point: .init(latitude: 35.7595, longitude: -5.8340)),
        .init(name: "Istanbul", country: "Türkiye", point: .init(latitude: 41.0082, longitude: 28.9784)),
        .init(name: "Cairo", country: "Egypt", point: .init(latitude: 30.0444, longitude: 31.2357)),
        .init(name: "Dubai", country: "UAE", point: .init(latitude: 25.2048, longitude: 55.2708)),
        .init(name: "New York", country: "United States", point: .init(latitude: 40.7128, longitude: -74.006)),
        .init(name: "Los Angeles", country: "United States", point: .init(latitude: 34.0522, longitude: -118.2437)),
        .init(name: "Toronto", country: "Canada", point: .init(latitude: 43.6532, longitude: -79.3832)),
        .init(name: "Mexico City", country: "Mexico", point: .init(latitude: 19.4326, longitude: -99.1332)),
        .init(name: "Rio de Janeiro", country: "Brazil", point: .init(latitude: -22.9068, longitude: -43.1729)),
        .init(name: "Tokyo", country: "Japan", point: .init(latitude: 35.6762, longitude: 139.6503)),
        .init(name: "Seoul", country: "South Korea", point: .init(latitude: 37.5665, longitude: 126.978)),
        .init(name: "Bangkok", country: "Thailand", point: .init(latitude: 13.7563, longitude: 100.5018)),
        .init(name: "Singapore", country: "Singapore", point: .init(latitude: 1.3521, longitude: 103.8198)),
        .init(name: "Sydney", country: "Australia", point: .init(latitude: -33.8688, longitude: 151.2093)),
        .init(name: "Auckland", country: "New Zealand", point: .init(latitude: -36.8485, longitude: 174.7633))
    ]
    static func nearby(_ p: GeoPoint) -> City? {
        examples.min(by: { $0.point.distance(to: p) < $1.point.distance(to: p) })
            .flatMap { $0.point.distance(to: p) < 30 ? $0 : nil }
    }
}
