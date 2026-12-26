import SwiftUI
import AVKit
import CoreTransferable
import UniformTypeIdentifiers

@MainActor
struct ExportView: View {
    let trip: Trip
    @Environment(\.dismiss) private var dismiss
    @StateObject private var state = ExportState()
    @State private var player: AVPlayer?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Text("Your story, ready to share.").font(.title.bold())
                if let player {
                    VideoPlayer(player: player)
                        .aspectRatio(trip.format.size.width / trip.format.size.height, contentMode: .fit)
                        .frame(maxHeight: 440)
                        .clipShape(RoundedRectangle(cornerRadius: 20))
                } else {
                    LivePreview(trip: trip, autoPlay: true)
                }
                Label(trip.format.title + " · HD · " + "\(trip.duration) s", systemImage: "film")
                    .font(.subheadline).foregroundStyle(.secondary)
                Text("Check the visible photos and places before sharing. The route is an approximate visual story.")
                    .font(.footnote).foregroundStyle(.secondary)
                if state.isExporting {
                    ProgressView(value: state.progress) {
                        Text("Rendering on your iPhone…")
                    }
                    Text(state.progress.formatted(.percent.precision(.fractionLength(0))))
                        .font(.caption.monospacedDigit())
                    Button("Cancel export", role: .cancel) { state.cancel() }
                        .buttonStyle(.bordered)
                } else if let file = state.result {
                    ShareLink(item: ShareableVideo(url: file), preview: SharePreview(trip.title, image: Image(systemName: "film"))) {
                        Label("Share MP4", systemImage: "square.and.arrow.up")
                            .font(.headline).frame(maxWidth: .infinity)
                    }
                    .buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("shareButton")
                    Text("Save to Files or share to your favorite app using the system share sheet.")
                        .font(.caption).foregroundStyle(.secondary)
                } else {
                    Button { state.start(trip) } label: {
                        Label("Render HD MP4", systemImage: "sparkles")
                            .font(.headline).frame(maxWidth: .infinity)
                    }.buttonStyle(.borderedProminent)
                    .accessibilityIdentifier("renderButton")
                }
            }.padding(20)
        }
        .navigationTitle("Export")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) {
                Button("Close") { player?.pause(); dismiss() }.disabled(state.isExporting)
            }
        }
        .interactiveDismissDisabled(state.isExporting)
        .onChange(of: state.result) { _, result in
            if let result { player = AVPlayer(url: result) }
        }
        .onDisappear { player?.pause() }
        .alert("Export failed", isPresented: Binding(get: { state.errorMessage != nil }, set: { if !$0 { state.errorMessage = nil } })) {
            Button("OK") { state.errorMessage = nil }
        } message: { Text(state.errorMessage ?? "") }
    }
}

private struct ShareableVideo: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .mpeg4Movie) { video in
            SentTransferredFile(video.url)
        }
    }
}
