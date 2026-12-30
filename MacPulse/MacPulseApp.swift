import SwiftUI

@main
struct MacPulseApp: App {
    @State private var store = SnapshotStore()
    @State private var settings = SettingsStore()

    var body: some Scene {
        WindowGroup(id: "main") {
            DashboardView()
                .environment(store)
                .environment(settings)
                .frame(minWidth: 720, minHeight: 640)
        }
        .defaultSize(width: 1180, height: 860)
        .windowStyle(.hiddenTitleBar)
        .commands {
            CommandGroup(after: .newItem) {
                Button(L("menu.export")) {
                    if let snapshot = store.snapshot { CSVExporter.export(snapshot) }
                }
                .keyboardShortcut("e", modifiers: [.command, .shift])
                .disabled(store.snapshot == nil)
            }
        }

        MenuBarExtra {
            MenuBarView()
                .environment(store)
                .environment(settings)
        } label: {
            MenuBarLabel()
                .environment(store)
                .environment(settings)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(settings)
                .environment(store)
        }
    }
}
