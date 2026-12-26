import Foundation
import AVFoundation
import CoreVideo
import UIKit
import Combine

enum ExportError: LocalizedError {
    case notEnoughStops, start, pixelBuffer, append, timedOut, finish
    var errorDescription: String? {
        switch self {
        case .notEnoughStops: String(localized: "Add at least two mapped stops before exporting.")
        case .start: String(localized: "The video encoder could not start.")
        case .pixelBuffer: String(localized: "Could not allocate a video frame.")
        case .append: String(localized: "Could not encode a video frame.")
        case .timedOut: String(localized: "The video encoder stopped responding.")
        case .finish: String(localized: "The video could not be finalized.")
        }
    }
}

enum VideoExporter {
    /// An async export uses the iOS 17-compatible AVAssetWriter adaptor API.
    /// No photos or coordinates are transferred to a remote service.
    static func export(trip: Trip, progress: @escaping @Sendable (Double) -> Void) async throws -> URL {
        guard trip.mappedStops.count >= 2 else { throw ExportError.notEnoughStops }
        let renderer = FrameRenderer(trip: trip)
        let width = Int(renderer.pixelSize.width), height = Int(renderer.pixelSize.height)
        let url = try StudioFiles.exportDirectory().appendingPathComponent("TravelMap-" + UUID().uuidString + ".mp4")
        let writer = try AVAssetWriter(outputURL: url, fileType: .mp4)
        let input = AVAssetWriterInput(mediaType: .video, outputSettings: [
            AVVideoCodecKey: AVVideoCodecType.h264,
            AVVideoWidthKey: width, AVVideoHeightKey: height,
            AVVideoCompressionPropertiesKey: [AVVideoAverageBitRateKey: 8_000_000,
                                               AVVideoExpectedSourceFrameRateKey: 30]
        ])
        input.expectsMediaDataInRealTime = false
        let attributes: [String: Any] = [
            kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32ARGB,
            kCVPixelBufferWidthKey as String: width,
            kCVPixelBufferHeightKey as String: height,
            kCVPixelBufferCGImageCompatibilityKey as String: true,
            kCVPixelBufferCGBitmapContextCompatibilityKey as String: true
        ]
        let adaptor = AVAssetWriterInputPixelBufferAdaptor(assetWriterInput: input, sourcePixelBufferAttributes: attributes)
        guard writer.canAdd(input) else { throw ExportError.start }
        writer.add(input)
        guard writer.startWriting() else { throw writer.error ?? ExportError.start }
        writer.startSession(atSourceTime: .zero)

        do {
            let fps: Int32 = 30
            let frameCount = max(1, min(30, trip.duration)) * Int(fps)
            for i in 0..<frameCount {
                try Task.checkCancellation()
                let deadline = ContinuousClock.now.advanced(by: .seconds(15))
                while !input.isReadyForMoreMediaData {
                    try Task.checkCancellation()
                    guard writer.status == .writing else { throw writer.error ?? ExportError.append }
                    guard ContinuousClock.now < deadline else { throw ExportError.timedOut }
                    try await Task.sleep(nanoseconds: 10_000_000)
                }
                try autoreleasepool {
                    guard let pool = adaptor.pixelBufferPool else { throw ExportError.pixelBuffer }
                    var pixelBuffer: CVPixelBuffer?
                    guard CVPixelBufferPoolCreatePixelBuffer(kCFAllocatorDefault, pool, &pixelBuffer) == kCVReturnSuccess,
                          let buffer = pixelBuffer else { throw ExportError.pixelBuffer }
                    let image = renderer.image(progress: Double(i) / Double(max(1, frameCount - 1)))
                    guard let cg = image.cgImage else { throw ExportError.pixelBuffer }
                    guard CVPixelBufferLockBaseAddress(buffer, []) == kCVReturnSuccess else { throw ExportError.pixelBuffer }
                    do {
                        defer { CVPixelBufferUnlockBaseAddress(buffer, []) }
                        guard let base = CVPixelBufferGetBaseAddress(buffer),
                          let ctx = CGContext(data: base, width: width, height: height, bitsPerComponent: 8,
                                              bytesPerRow: CVPixelBufferGetBytesPerRow(buffer),
                                              space: CGColorSpaceCreateDeviceRGB(),
                                              bitmapInfo: CGImageAlphaInfo.noneSkipFirst.rawValue) else {
                        throw ExportError.pixelBuffer
                    }
                    ctx.draw(cg, in: CGRect(x: 0, y: 0, width: width, height: height))
                    }
                    let pts = CMTime(value: Int64(i), timescale: fps)
                    guard adaptor.append(buffer, withPresentationTime: pts) else {
                        throw writer.error ?? ExportError.append
                    }
                }
                if i % 8 == 0 { progress(Double(i) / Double(frameCount)) }
            }
            input.markAsFinished()
            writer.endSession(atSourceTime: CMTime(value: Int64(frameCount), timescale: fps))
            await withCheckedContinuation { (continuation: CheckedContinuation<Void, Never>) in
                writer.finishWriting { continuation.resume() }
            }
            try Task.checkCancellation()
            guard writer.status == .completed else { throw writer.error ?? ExportError.finish }
            progress(1)
            return url
        } catch {
            if writer.status == .writing { writer.cancelWriting() }
            try? FileManager.default.removeItem(at: url)
            throw error
        }
    }
}

@MainActor
final class ExportState: ObservableObject {
    @Published private(set) var progress: Double = 0
    @Published private(set) var isExporting = false
    @Published private(set) var result: URL?
    @Published var errorMessage: String?
    private var work: Task<URL, Error>?
    private var runID = UUID()

    func start(_ trip: Trip) {
        guard !isExporting else { return }
        let id = UUID()
        runID = id
        progress = 0; isExporting = true; errorMessage = nil; result = nil
        let task = Task.detached(priority: .userInitiated) { [weak self] in
            try await VideoExporter.export(trip: trip) { value in
                Task { @MainActor [weak self] in
                    guard let self, self.runID == id, self.isExporting else { return }
                    self.progress = value
                }
            }
        }
        work = task
        Task { [weak self] in
            do {
                let file = try await task.value
                guard let self, self.runID == id else {
                    try? FileManager.default.removeItem(at: file)
                    return
                }
                self.progress = 1; self.result = file
            } catch is CancellationError {
                // Cancel is explicitly controlled by the user.
            } catch {
                if self?.runID == id { self?.errorMessage = error.localizedDescription }
            }
            if self?.runID == id { self?.isExporting = false; self?.work = nil }
        }
    }
    func cancel() { work?.cancel() }
}
