import SwiftUI

@main
@MainActor
struct TravelMapStudioApp: App {
    @StateObject private var store = StudioStore()
    var body: some Scene {
        WindowGroup {
            StudioHome()
                .environmentObject(store)
                .tint(Color(red: 0.13, green: 0.49, blue: 0.46))
        }
    }
}
