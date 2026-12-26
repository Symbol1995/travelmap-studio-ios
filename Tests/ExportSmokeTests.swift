import XCTest
import AVFoundation
import UIKit
@testable import TravelMapStudio

final class ExportSmokeTests: XCTestCase {
    func testDemoExportsPlayableVideo() async throws {
        var trip = Trip.demo
        // Short smoke-test render; the production UI offers 10–30 seconds.
        trip.duration = 1
        let file = try await VideoExporter.export(trip: trip, progress: { _ in })
        defer { try? FileManager.default.removeItem(at: file) }
        let asset = AVURLAsset(url: file)
        let tracks = try await asset.loadTracks(withMediaType: .video)
        let track = try XCTUnwrap(tracks.first)
        let size = try await track.load(.naturalSize)
        XCTAssertEqual(size.width, 1080, accuracy: 1)
        XCTAssertEqual(size.height, 1920, accuracy: 1)
        let duration = try await asset.load(.duration)
        XCTAssertEqual(CMTimeGetSeconds(duration), 1, accuracy: 0.1)
    }
    func testImportWithoutGPSKeepsPhoto() throws {
        let renderer = UIGraphicsImageRenderer(size: CGSize(width: 50, height: 50))
        let image = renderer.image { context in
            UIColor.blue.setFill()
            context.cgContext.fill(CGRect(x: 0, y: 0, width: 50, height: 50))
        }
        let data = try XCTUnwrap(image.jpegData(compressionQuality: 0.8))
        let stop = try PhotoImporter.importData(data, identifier: "local-test")
        XCTAssertNil(stop.point)
        let file = try XCTUnwrap(StudioFiles.photoURL(stop.imageFile))
        defer { try? FileManager.default.removeItem(at: file) }
        XCTAssertTrue(FileManager.default.fileExists(atPath: file.path))
    }
}
