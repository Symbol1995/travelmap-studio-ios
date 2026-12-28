import SwiftUI

@MainActor
struct StudioHome: View {
    @EnvironmentObject private var store: StudioStore
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @State private var activeTrip: Trip?
    @State private var toDelete: Trip?
    @State private var showingAbout = false
    @State private var showingPaywall = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 22) {
                    hero
                    HStack {
                        Text("Your trips").font(.title2.bold())
                        Spacer()
                        Button {
                            activeTrip = Trip(title: String(localized: "My trip"))
                        } label: {
                            Label("New trip", systemImage: "plus.circle.fill")
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                    if store.trips.isEmpty {
                        VStack(alignment: .leading, spacing: 12) {
                            Image(systemName: "map").font(.system(size: 30)).foregroundStyle(.teal)
                            Text("Every journey starts somewhere.").font(.headline)
                            Text("Choose vacation photos or add two places to make your first animated route.")
                                .foregroundStyle(.secondary)
                                .font(.subheadline)
                            Button {
                                activeTrip = .demo
                            } label: {
                                Label("Explore a sample trip", systemImage: "play.circle")
                            }
                            .accessibilityIdentifier("sampleTripButton")
                            .buttonStyle(.bordered)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(20)
                        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 22))
                    } else {
                        ForEach(store.trips) { trip in
                            Button { activeTrip = trip } label: {
                                HStack(alignment: .center, spacing: 14) {
                                    Image(systemName: "map.fill")
                                        .font(.system(size: 25, weight: .semibold))
                                        .frame(width: 56, height: 56)
                                        .foregroundStyle(.teal)
                                        .background(.teal.opacity(0.13), in: RoundedRectangle(cornerRadius: 15))
                                    VStack(alignment: .leading, spacing: 5) {
                                        Text(trip.title.isEmpty ? String(localized: "Untitled trip") : trip.title)
                                            .font(.headline)
                                        Text(String(format: String(localized: "%lld mapped stops"), Int64(trip.mappedStops.count)))
                                            .font(.caption).foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Image(systemName: "chevron.forward").font(.caption.bold()).foregroundStyle(.tertiary)
                                }
                                .padding(16)
                                .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 20))
                            }
                            .buttonStyle(.plain)
                            .contextMenu {
                                Button(role: .destructive) { toDelete = trip } label: {
                                    Label("Delete trip", systemImage: "trash")
                                }
                            }
                        }
                    }
                    Label("Local by design. Only photos you choose are imported.", systemImage: "lock.shield")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 12)
                    Button {
                        showingAbout = true
                    } label: {
                        Label("Privacy, support & about", systemImage: "info.circle")
                            .font(.footnote.weight(.medium))
                    }
                    .accessibilityIdentifier("aboutButton")
                    .padding(.bottom, 8)
                }
                .padding(20)
            }
            .background(Color(uiColor: .systemGroupedBackground))
            .navigationTitle("TravelMap Studio")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button { showingPaywall = true } label: {
                        Label(subscriptions.isPro ? "Pro" : "Go Pro", systemImage: "sparkles")
                            .font(.subheadline.weight(.semibold))
                    }
                    .accessibilityIdentifier("proButton")
                }
                ToolbarItem(placement: .topBarTrailing) {
                    Button { showingAbout = true } label: {
                        Image(systemName: "gearshape")
                    }
                    .accessibilityLabel("Settings, privacy and support")
                    .accessibilityIdentifier("settingsButton")
                }
            }
            .sheet(isPresented: $showingAbout) { AboutView() }
            .sheet(isPresented: $showingPaywall) { PaywallView() }
            .sheet(item: $activeTrip) { trip in
                NavigationStack {
                    TripEditor(trip: trip)
                }
            }
            .confirmationDialog("Delete this local trip?", isPresented: Binding(
                get: { toDelete != nil }, set: { if !$0 { toDelete = nil } }
            ), titleVisibility: .visible) {
                Button("Delete trip", role: .destructive) {
                    if let trip = toDelete { store.delete(trip) }
                    toDelete = nil
                }
            } message: { Text("This removes the project and its imported copies, not your original Photos library images.") }
            .alert("Storage error", isPresented: Binding(
                get: { store.errorMessage != nil }, set: { if !$0 { store.errorMessage = nil } }
            )) {
                Button("OK") { store.errorMessage = nil }
            } message: { Text(store.errorMessage ?? "") }
        }
    }

    private var hero: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 30).fill(Color(red: 0.07, green: 0.17, blue: 0.23))
            RouteIllustration()
                .frame(height: 120)
                .opacity(0.45)
                .padding(.top, 150)
                .padding(.horizontal, 150)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 13) {
                Label("YOUR JOURNEY. YOUR STORY.", systemImage: "sparkles")
                    .font(.caption.weight(.heavy))
                    .tracking(1.0)
                    .foregroundStyle(Color(red: 0.55, green: 0.97, blue: 0.80))
                Text("Make your travels move.")
                    .font(.system(size: 34, weight: .bold, design: .rounded))
                    .foregroundStyle(.white)
                    .fixedSize(horizontal: false, vertical: true)
                    .padding(.trailing, 25)
                Text("Create a cinematic route from the places and photos you love.")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.76))
                Spacer(minLength: 45)
                Button {
                    activeTrip = Trip(title: String(localized: "My trip"))
                } label: {
                    HStack {
                        Image(systemName: "plus")
                        Text("Create a trip")
                        Spacer()
                        Image(systemName: "arrow.forward")
                    }
                    .font(.headline)
                    .padding(16)
                    .foregroundStyle(Color(red: 0.07, green: 0.17, blue: 0.23))
                    .background(Color(red: 0.55, green: 0.97, blue: 0.80), in: RoundedRectangle(cornerRadius: 17))
                }
            }
            .padding(23)
        }
        .frame(minHeight: 310)
    }
}

private struct RouteIllustration: View {
    var body: some View {
        Canvas { context, size in
            let coords: [(CGFloat, CGFloat)] = [(0.05, 0.82), (0.25, 0.45), (0.49, 0.63), (0.76, 0.16), (0.95, 0.37)]
            let points = coords.map { CGPoint(x: $0.0 * size.width, y: $0.1 * size.height) }
            var p = Path()
            guard let first = points.first else { return }
            p.move(to: first); points.dropFirst().forEach { p.addLine(to: $0) }
            context.stroke(p, with: .color(.mint), style: StrokeStyle(lineWidth: 3, lineCap: .round, lineJoin: .round, dash: [8, 6]))
            for point in points {
                let r = CGRect(x: point.x - 6, y: point.y - 6, width: 12, height: 12)
                context.fill(Path(ellipseIn: r), with: .color(.mint))
            }
        }
    }
}
