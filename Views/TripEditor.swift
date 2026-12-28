import SwiftUI
import PhotosUI
import UIKit

private struct StopSheet: Identifiable {
    var stop: Stop
    var isNew: Bool
    var id: UUID { stop.id }
}

@MainActor
struct TripEditor: View {
    @EnvironmentObject private var store: StudioStore
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss
    @State var trip: Trip
    @State private var pickedPhotos: [PhotosPickerItem] = []
    @State private var importInProgress = false
    @State private var message: String?
    @State private var stopSheet: StopSheet?
    @State private var confirmingExport = false
    @State private var exportPreview = false
    @State private var showingPaywall = false

    private var isValidForExport: Bool { trip.mappedStops.count >= 2 && !importInProgress }
    private var allMapped: Bool { trip.stops.count == trip.mappedStops.count }
    private var remainingSlots: Int { max(0, 30 - trip.stops.count) }

    var body: some View {
        List {
            Section {
                LivePreview(trip: trip, autoPlay: false)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                TextField("Trip title", text: $trip.title)
                    .font(.headline)
                    .accessibilityIdentifier("tripTitleField")
                    .onChange(of: trip.title) { _, value in
                        if value.count > 70 { trip.title = String(value.prefix(70)) }
                    }
                HStack {
                    Label(String(format: String(localized: "%lld mapped stops"), Int64(trip.mappedStops.count)), systemImage: "mappin.and.ellipse")
                    Spacer()
                    Text("≈\(Int(trip.distanceKM.rounded())) km").monospacedDigit()
                }
                .font(.subheadline).foregroundStyle(.secondary)
            } header: { Text("Preview") }
            Section {
                Picker("Style", selection: Binding(
                    get: { trip.theme },
                    set: { next in
                        if subscriptions.canUse(theme: next) {
                            trip.theme = next
                        } else {
                            showingPaywall = true
                        }
                    }
                )) {
                    ForEach(StudioTheme.allCases) { theme in
                        if theme.isProOnly && !subscriptions.isPro {
                            Label(theme.title, systemImage: "lock.fill").tag(theme)
                        } else {
                            Text(theme.title).tag(theme)
                        }
                    }
                }
                Picker("Export format", selection: Binding(
                    get: { trip.format },
                    set: { next in
                        if subscriptions.canUse(format: next) {
                            trip.format = next
                        } else {
                            showingPaywall = true
                        }
                    }
                )) {
                    ForEach(StudioFormat.allCases) { format in
                        if format.isProOnly && !subscriptions.isPro {
                            Label(format.title, systemImage: "lock.fill").tag(format)
                        } else {
                            Text(format.title).tag(format)
                        }
                    }
                }
                Picker("Duration", selection: Binding(
                    get: { trip.duration },
                    set: { next in
                        if subscriptions.canUse(duration: next) {
                            trip.duration = next
                        } else {
                            showingPaywall = true
                        }
                    }
                )) {
                    ForEach([10, 15, 20, 30], id: \.self) { seconds in
                        if Trip.isProDuration(seconds) && !subscriptions.isPro {
                            Label("\(seconds) s", systemImage: "lock.fill").tag(seconds)
                        } else {
                            Text("\(seconds) s").tag(seconds)
                        }
                    }
                }
                if !subscriptions.isPro {
                    Button {
                        showingPaywall = true
                    } label: {
                        Label("Unlock Pro styles, durations & formats", systemImage: "sparkles")
                            .font(.subheadline.weight(.medium))
                    }
                    .accessibilityIdentifier("editorProButton")
                }
                Toggle("Approximate first and last locations", isOn: $trip.coarseEndpoints)
                Text("Rounding endpoints reduces map precision. Names and photos may still reveal places; review before sharing.")
                    .font(.caption).foregroundStyle(.secondary)
            } header: { Text("Make it yours") }

            Section {
                PhotosPicker(selection: $pickedPhotos, maxSelectionCount: max(1, remainingSlots),
                             matching: .images, preferredItemEncoding: .current) {
                    Label("Add photos", systemImage: "photo.on.rectangle.angled")
                }
                .disabled(importInProgress || remainingSlots == 0)
                Button {
                    stopSheet = StopSheet(stop: Stop(name: "", point: nil), isNew: true)
                } label: {
                    Label("Add a place", systemImage: "mappin.circle")
                }
                .disabled(importInProgress || remainingSlots == 0)
                if importInProgress {
                    ProgressView("Reading selected photos…")
                }
                if !allMapped {
                    Label("Some photos have no location. Tap each to place it manually.", systemImage: "location.slash")
                        .font(.caption).foregroundStyle(.orange)
                }
                ForEach(trip.stops) { stop in
                    Button { stopSheet = StopSheet(stop: stop, isNew: false) } label: {
                        HStack(spacing: 12) {
                            if let url = StudioFiles.photoURL(stop.imageFile),
                               let image = UIImage(contentsOfFile: url.path) {
                                Image(uiImage: image).resizable().scaledToFill()
                                    .frame(width: 44, height: 44).clipped()
                                    .clipShape(RoundedRectangle(cornerRadius: 9))
                            } else {
                                Image(systemName: "mappin.circle.fill")
                                    .font(.system(size: 31))
                                    .foregroundStyle(.teal)
                                    .frame(width: 44, height: 44)
                            }
                            VStack(alignment: .leading, spacing: 4) {
                                Text(stop.name).foregroundStyle(.primary)
                                Text(stop.point == nil ? String(localized: "Location needed") :
                                     stop.date?.formatted(date: .abbreviated, time: .omitted) ?? String(localized: "Manual stop"))
                                    .font(.caption).foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.forward").font(.caption).foregroundStyle(.tertiary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Edit location and name")
                }
                .onDelete { trip.stops.remove(atOffsets: $0) }
                .onMove { trip.stops.move(fromOffsets: $0, toOffset: $1) }
                if trip.stops.count > 1 {
                    Button {
                        // Keep the relative order of undated entries at the end.
                        trip.stops = trip.stops.enumerated().sorted { lhs, rhs in
                            let a = lhs.element.date ?? .distantFuture, b = rhs.element.date ?? .distantFuture
                            return a == b ? lhs.offset < rhs.offset : a < b
                        }.map(\.element)
                    } label: {
                        Label("Sort by photo date", systemImage: "calendar")
                    }
                }
            } header: { Text("Route stops") }
            Section {
                Button {
                    if subscriptions.requiresPro(for: trip) {
                        showingPaywall = true
                    } else {
                        confirmingExport = true
                    }
                } label: {
                    Label("Export HD video", systemImage: "film")
                        .frame(maxWidth: .infinity)
                        .font(.headline)
                }
                .buttonStyle(.borderedProminent)
                .disabled(!isValidForExport)
                .accessibilityIdentifier("exportButton")
                Text("Video uses an offline schematic map and straight segments between stops; not a recorded navigation path.")
                    .font(.caption).foregroundStyle(.secondary)
            }
        }
        .navigationTitle("Trip studio")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .cancellationAction) { Button("Done") { if store.save(trip) { dismiss() } }.disabled(importInProgress) }
            ToolbarItem(placement: .topBarTrailing) { EditButton().disabled(importInProgress) }
        }
        .interactiveDismissDisabled(importInProgress)
        .onAppear { store.save(trip) }
        .onChange(of: trip) { _, next in store.save(next) }
        .onChange(of: pickedPhotos) { _, picked in
            guard !picked.isEmpty && !importInProgress else { return }
            Task { await importItems(picked) }
        }
        .sheet(item: $stopSheet) { item in
            NavigationStack {
                StopEditor(stop: item.stop) { changed in
                    if item.isNew { trip.stops.append(changed) }
                    else if let i = trip.stops.firstIndex(where: { $0.id == changed.id }) { trip.stops[i] = changed }
                    stopSheet = nil
                }
            }
        }
        .confirmationDialog("Review before exporting", isPresented: $confirmingExport, titleVisibility: .visible) {
            Button("Continue to preview") { exportPreview = true }
                .accessibilityIdentifier("continueToPreviewButton")
        } message: {
            Text(allMapped
                 ? String(localized: "Review the route, names, photos and locations before sharing.")
                 : String(localized: "Unmapped photos will be omitted from this video. You can place them manually first."))
        }
        .sheet(isPresented: $exportPreview) {
            NavigationStack { ExportView(trip: trip) }
        }
        .sheet(isPresented: $showingPaywall) {
            PaywallView()
        }
        .alert("Storage error", isPresented: Binding(get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } })) {
            Button("OK") { store.errorMessage = nil }
        } message: { Text(store.errorMessage ?? "") }
        .alert("Photo import", isPresented: Binding(get: { message != nil }, set: { if !$0 { message = nil } })) {
            Button("OK") { message = nil }
        } message: { Text(message ?? "") }
    }

    @MainActor private func importItems(_ items: [PhotosPickerItem]) async {
        importInProgress = true
        defer { pickedPhotos = []; importInProgress = false }
        let room = remainingSlots
        var accepted: [Stop] = []
        var failures = 0
        var seen = Set(trip.stops.compactMap(\.imageIdentifier))
        for item in items.prefix(room) {
            if let id = item.itemIdentifier, seen.contains(id) { continue }
            do {
                let stop = try await PhotoImporter.importPhoto(item)
                if let id = stop.imageIdentifier { seen.insert(id) }
                accepted.append(stop)
            } catch { failures += 1 }
        }
        accepted = accepted.enumerated().sorted {
            let a = $0.element.date ?? .distantFuture, b = $1.element.date ?? .distantFuture
            return a == b ? $0.offset < $1.offset : a < b
        }.map(\.element)
        trip.stops.append(contentsOf: accepted)
        if failures > 0 {
            message = String(format: String(localized: "%lld photos could not be loaded. Try downloading originals to your device and selecting them again."), Int64(failures))
        }
    }
}
