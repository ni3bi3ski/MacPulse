import SwiftUI

@main
struct MacPulseMobileApp: App {
    @State private var client = RemoteClient()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environment(client)
                .preferredColorScheme(.dark)
        }
    }
}

struct RootView: View {
    @Environment(RemoteClient.self) private var client

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [
                    Color(red: 0.03, green: 0.05, blue: 0.09),
                    Color(red: 0.05, green: 0.09, blue: 0.14),
                    Color(red: 0.02, green: 0.04, blue: 0.07)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if let snapshot = client.snapshot {
                MobileDashboardView(snapshot: snapshot)
            } else {
                ConnectView()
            }
        }
        .task { client.startBrowsing() }
    }
}
