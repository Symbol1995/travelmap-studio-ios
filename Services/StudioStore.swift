import SwiftUI
import Foundation

enum StudioFiles {
    static func root() throws -> URL {
        let base = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                              appropriateFor: nil, create: true)
        var dir = base.appendingPathComponent("TravelMapStudio", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var values = URLResourceValues()
        values.isExcludedFromBackup = true
        try dir.setResourceValues(values)
        return dir
    }
    static func photos() throws -> URL {
        let dir = try root().appendingPathComponent("Photos", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
    static func photoURL(_ filename: String?) -> URL? {
        guard let filename, UUID(uuidString: String(filename.dropLast(4))) != nil,
              filename.hasSuffix(".jpg") else { return nil }
        return try? photos().appendingPathComponent(filename)
    }
    /// Removes imported photo copies that no saved trip references any more
    /// (for example after an interrupted import or a failed save).
    /// Never touches referenced files or files that are not app-generated UUID JPEGs.
    /// Call only at launch, before any import can be in progress.
    static func removeOrphanPhotos(referenced: Set<String>) {
        guard let dir = try? photos(),
              let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
        for url in files {
            let name = url.lastPathComponent
            guard name.hasSuffix(".jpg"), UUID(uuidString: String(name.dropLast(4))) != nil,
                  !referenced.contains(name) else { continue }
            try? FileManager.default.removeItem(at: url)
        }
    }
    /// Removes exported MP4 files left in the temporary export folder from earlier sessions.
    /// Call only at launch, when no share sheet from this app can still reference them.
    static func removeStaleExports() {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("TravelMapExports", isDirectory: true)
        guard let files = try? FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: nil) else { return }
        for url in files where url.pathExtension.lowercased() == "mp4" {
            try? FileManager.default.removeItem(at: url)
        }
    }
    static func exportDirectory() throws -> URL {
        let dir = FileManager.default.temporaryDirectory.appendingPathComponent("TravelMapExports", isDirectory: true)
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }
}

@MainActor
final class StudioStore: ObservableObject {
    @Published private(set) var trips: [Trip] = []
    @Published var errorMessage: String?
    private var canWrite = true

    init() {
        #if DEBUG
        // UI tests / screenshot capture start from a clean local library.
        if ProcessInfo.processInfo.arguments.contains("-uitest-reset"), let dir = try? StudioFiles.root() {
            try? FileManager.default.removeItem(at: dir)
        }
        #endif
        do {
            let url = try StudioFiles.root().appendingPathComponent("trips.json")
            if FileManager.default.fileExists(atPath: url.path) {
                trips = try JSONDecoder().decode([Trip].self, from: Data(contentsOf: url))
            }
            // Only clean up when the saved library was read successfully.
            StudioFiles.removeOrphanPhotos(referenced: Set(trips.flatMap { $0.stops.compactMap(\.imageFile) }))
            StudioFiles.removeStaleExports()
        } catch {
            canWrite = false
            errorMessage = error.localizedDescription
        }
    }
    /// Returns true only when the trip was written to disk.
    @discardableResult
    func save(_ trip: Trip) -> Bool {
        guard canWrite else {
            errorMessage = errorMessage ?? String(localized: "Your trips could not be loaded, so changes cannot be saved.")
            return false
        }
        var next = trips
        if let index = next.firstIndex(where: { $0.id == trip.id }) { next[index] = trip }
        else { next.insert(trip, at: 0) }
        return write(next)
    }
    @discardableResult
    func delete(_ trip: Trip) -> Bool {
        guard canWrite else { return false }
        return write(trips.filter { $0.id != trip.id })
    }
    @discardableResult
    private func write(_ next: [Trip]) -> Bool {
        do {
            let directory = try StudioFiles.root()
            let data = try JSONEncoder().encode(next)
            try data.write(to: directory.appendingPathComponent("trips.json"), options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            let removed = Set(trips.flatMap { $0.stops.compactMap(\.imageFile) })
                .subtracting(next.flatMap { $0.stops.compactMap(\.imageFile) })
            trips = next
            for file in removed {
                if let url = StudioFiles.photoURL(file) { try? FileManager.default.removeItem(at: url) }
            }
            return true
        } catch {
            errorMessage = error.localizedDescription
            return false
        }
    }
}
