import SwiftUI

@main
@MainActor
struct TravelMapStudioApp: App {
    @StateObject private var store = StudioStore()
    @StateObject private var subscriptions = SubscriptionManager()

    var body: some Scene {
        WindowGroup {
            StudioHome()
                .environmentObject(store)
                .environmentObject(subscriptions)
                .tint(Color(red: 0.13, green: 0.49, blue: 0.46))
                .task {
                    await subscriptions.start()
                }
        }
    }
}
