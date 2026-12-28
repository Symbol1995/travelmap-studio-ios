import XCTest
@testable import TravelMapStudio

final class TripTests: XCTestCase {
    func testCoordinatesAndDistance() {
        let origin = GeoPoint(latitude: 0, longitude: 0)
        XCTAssertTrue(origin.isValid)
        XCTAssertFalse(GeoPoint(latitude: .nan, longitude: 0).isValid)
        XCTAssertFalse(GeoPoint(latitude: 91, longitude: 0).isValid)
        XCTAssertEqual(origin.distance(to: .init(latitude: 0, longitude: 1)), 111.195, accuracy: 0.02)
    }
    func testDatelineAndAnimation() {
        XCTAssertEqual(RouteMath.unwrapped([179, -179, 178]), [179, 181, 178])
        XCTAssertEqual(RouteMath.progress(1, count: 3).0, 1)
        XCTAssertEqual(RouteMath.progress(1, count: 3).1, 1)
        XCTAssertEqual(RouteMath.progress(0.5, count: 1).0, 0)
    }
    func testPrivacyAndSkippedPhotos() {
        let original = GeoPoint(latitude: 52.525, longitude: 13.405)
        let trip = Trip(title: "Privacy", stops: [
            Stop(name: "Berlin", point: original),
            Stop(name: "No GPS", point: nil),
            Stop(name: "Paris", point: .init(latitude: 48.8566, longitude: 2.3522))
        ])
        XCTAssertEqual(trip.stops[0].point, original)
        XCTAssertEqual(trip.mappedStops.count, 2)
        XCTAssertEqual(trip.mappedStops.first?.point?.latitude, 52.5)
        XCTAssertGreaterThan(trip.distanceKM, 800)
    }
    func testLocalModelRoundTrip() throws {
        let trip = Trip.demo
        let restored = try JSONDecoder().decode(Trip.self, from: JSONEncoder().encode(trip))
        XCTAssertEqual(restored, trip)
        XCTAssertEqual(restored.mappedStops.count, 4)
    }
    func testProFeatureGating() {
        XCTAssertFalse(StudioTheme.midnight.isProOnly)
        XCTAssertTrue(StudioTheme.postcard.isProOnly)
        XCTAssertTrue(StudioTheme.sunset.isProOnly)
        XCTAssertFalse(StudioFormat.vertical.isProOnly)
        XCTAssertTrue(StudioFormat.landscape.isProOnly)
        XCTAssertTrue(StudioFormat.square.isProOnly)
        XCTAssertFalse(Trip.isProDuration(10))
        XCTAssertFalse(Trip.isProDuration(15))
        XCTAssertTrue(Trip.isProDuration(20))
        XCTAssertTrue(Trip.isProDuration(30))
        let demo = Trip.demo
        XCTAssertFalse(demo.theme.isProOnly)
        XCTAssertFalse(demo.format.isProOnly)
        XCTAssertFalse(Trip.isProDuration(demo.duration))
    }
}
