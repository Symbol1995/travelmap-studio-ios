import SwiftUI

enum StudioLinks {
    static let privacy = URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/travelmap-studio/privacy/")!
    static let support = URL(string: "https://symbol1995.github.io/meme-creator-privacy-policy/travelmap-studio/support/")!
}

/// Privacy, support and map attribution, reachable from the home screen toolbar.
@MainActor
struct AboutView: View {
    @Environment(\.dismiss) private var dismiss

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "1.0"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "1"
        return String(format: String(localized: "Version %1$@ (%2$@)"), version, build)
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("TravelMap Studio").font(.headline)
                        Text(versionText).font(.footnote).foregroundStyle(.secondary)
                        Text("Turn the places and photos you choose into an animated travel map video. Everything is created and stored on your iPhone.")
                            .font(.subheadline)
                    }
                    .padding(.vertical, 4)
                }
                Section {
                    Label("No account, no ads, no tracking. Only photos you select are imported, and they stay on this device.", systemImage: "lock.shield")
                        .font(.subheadline)
                    Link(destination: StudioLinks.privacy) {
                        Label("Privacy Policy", systemImage: "hand.raised")
                    }
                    .accessibilityIdentifier("privacyPolicyLink")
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
        }
    }
}
