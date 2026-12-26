import SwiftUI
import UIKit

@MainActor
struct LivePreview: View {
    let trip: Trip
    var autoPlay: Bool = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var renderer: FrameRenderer?
    @State private var still: UIImage?
    @State private var playing = false
    @State private var started = Date()

    var body: some View {
        VStack(spacing: 12) {
            Group {
                if let renderer, playing && !reduceMotion {
                    TimelineView(.animation(minimumInterval: 1.0 / 12.0)) { context in
                        let elapsed = context.date.timeIntervalSince(started)
                        let duration = Double(max(1, trip.duration))
                        let progress = min(1, max(0, elapsed.truncatingRemainder(dividingBy: duration) / duration))
                        Image(uiImage: renderer.image(progress: progress)).resizable().scaledToFit()
                    }
                } else if let still {
                    Image(uiImage: still).resizable().scaledToFit()
                } else {
                    ZStack {
                        RoundedRectangle(cornerRadius: 24).fill(.quaternary)
                        ProgressView()
                    }.aspectRatio(trip.format.size.width / trip.format.size.height, contentMode: .fit)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: 420)
            .clipShape(RoundedRectangle(cornerRadius: 21))
            .accessibilityLabel("Animated map video preview")
            HStack(spacing: 12) {
                Button {
                    started = Date()
                    playing.toggle()
                } label: {
                    Label(playing ? String(localized: "Pause preview") : String(localized: "Play preview"), systemImage: playing ? "pause.fill" : "play.fill")
                        .font(.subheadline.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .disabled(trip.mappedStops.count < 2 || reduceMotion)
                if reduceMotion {
                    Text("Motion reduced").font(.caption).foregroundStyle(.secondary)
                }
            }
        }
        .padding(12)
        .task(id: trip) {
            let r = FrameRenderer(trip: trip, preview: true)
            guard !Task.isCancelled else { return }
            renderer = r
            still = r.image(progress: 0.7)
            playing = autoPlay && trip.mappedStops.count >= 2 && !reduceMotion
            started = Date()
        }
        .onDisappear { playing = false }
    }
}
