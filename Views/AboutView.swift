import SwiftUI

enum StudioLinks {
    static let privacy = URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/travelmap-studio/privacy/")!
    static let support = URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/travelmap-studio/support/")!
    static let terms = URL(string: "https://www.apple.com/legal/internet-services/itunes/dev/stdeula/")!
}

@MainActor
struct AboutView: View {
    @EnvironmentObject private var subscriptions: SubscriptionManager
    @Environment(\.dismiss) private var dismiss
    @State private var showingPaywall = false

    private var versionText: String {
        let info = Bundle.main.infoDictionary
        let short = info?["CFBundleShortVersionString"] as? String ?? "1.0"
        let build = info?["CFBundleVersion"] as? String ?? "1"
        return "\(short) (\(build))"
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("TravelMap Studio").font(.headline)
                        Text(String(format: String(localized: "Version %@"), versionText))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        Text("Turn the places and photos you choose into an animated travel map video. Everything is created and stored on your iPhone.")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    if subscriptions.isPro {
                        Label("TravelMap Studio Pro is active", systemImage: "checkmark.seal.fill")
                            .foregroundStyle(.teal)
                    } else {
                        Button {
                            showingPaywall = true
                        } label: {
                            Label("Upgrade to TravelMap Studio Pro", systemImage: "sparkles")
                        }
                        .accessibilityIdentifier("aboutProButton")
                    }
                    Button {
                        Task { await subscriptions.restore() }
                    } label: {
                        Label("Restore Purchases", systemImage: "arrow.clockwise")
                    }
                    .disabled(subscriptions.isBusy)
                } header: {
                    Text("Subscription")
                }
                Section {
                    Label("No account, no ads, no tracking. Only photos you select are imported, and they stay on this device.", systemImage: "lock.shield")
                        .font(.subheadline)
                    Link(destination: StudioLinks.privacy) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                    .accessibilityIdentifier("privacyPolicyLink")
                    Link(destination: StudioLinks.terms) {
                        Label("Terms of Use", systemImage: "doc.text")
                    }
                    .accessibilityIdentifier("termsOfUseLink")
                    Link(destination: StudioLinks.support) {
                        Label("Support", systemImage: "questionmark.circle")
                    }
                    .accessibilityIdentifier("supportLink")
                } header: {
                    Text("Privacy & Support")
                }
                Section {
                    Text("The offline schematic map is drawn from Natural Earth data, which is in the public domain. It is generalised and not intended for navigation or as a statement of borders.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link(destination: URL(string: "https://www.naturalearthdata.com/about/terms-of-use/")!) {
                        Label("Natural Earth terms of use", systemImage: "globe")
                    }
                } header: {
                    Text("Map data")
                }
            }
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            .sheet(isPresented: $showingPaywall) {
                PaywallView()
            }
            .alert("TravelMap Studio Pro", isPresented: Binding(
                get: { subscriptions.statusMessage != nil },
                set: { if !$0 { subscriptions.statusMessage = nil } }
            )) {
                Button("OK") { subscriptions.statusMessage = nil }
            } message: {
                Text(subscriptions.statusMessage ?? "")
            }
        }
    }
}
