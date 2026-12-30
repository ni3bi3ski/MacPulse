import SwiftUI

struct SettingsView: View {
    @Environment(SettingsStore.self) private var settings
    @Environment(SnapshotStore.self) private var store

    var body: some View {
        Form {
            Section {
                Picker(L("settings.interval"), selection: Binding(get: { settings.refreshInterval }, set: { settings.refreshInterval = $0 })) {
                    Text("1 s").tag(1.0)
                    Text("2 s").tag(2.0)
                    Text("3 s").tag(3.0)
                    Text("5 s").tag(5.0)
                }
                Text(L("settings.interval.description"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text(L("settings.refresh"))
            }

            Section {
                thresholdSlider(title: L("settings.ram"), value: Binding(get: { settings.ramThreshold }, set: { settings.ramThreshold = $0 }), range: 50...99, suffix: "%")
                thresholdSlider(title: L("settings.cpu"), value: Binding(get: { settings.cpuThreshold }, set: { settings.cpuThreshold = $0 }), range: 50...100, suffix: "%")
                thresholdSlider(title: L("settings.temperature"), value: Binding(get: { settings.temperatureThreshold }, set: { settings.temperatureThreshold = $0 }), range: 60...110, suffix: " °C")
            } header: {
                Text(L("settings.thresholds"))
            } footer: {
                Text(L("settings.thresholds.description"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Section {
                Toggle(L("settings.notifications"), isOn: Binding(get: { settings.notificationsEnabled }, set: { settings.notificationsEnabled = $0 }))
                Toggle(L("settings.menubar"), isOn: Binding(get: { settings.menuBarMetrics }, set: { settings.menuBarMetrics = $0 }))
                LabeledContent(L("settings.sampling"), value: store.isRunning ? L("settings.running") : L("settings.stopped"))
                HStack {
                    Button(store.isRunning ? L("settings.stop") : L("settings.start")) {
                        store.isRunning ? store.stop() : store.start()
                    }
                    Spacer()
                    Button(L("settings.reset")) {
                        settings.refreshInterval = 1
                        settings.ramThreshold = 90
                        settings.cpuThreshold = 90
                        settings.temperatureThreshold = 90
                        settings.notificationsEnabled = true
                        settings.menuBarMetrics = true
                    }
                }
            } header: {
                Text(L("settings.general"))
            }

            Section {
                Text(L("settings.privacy"))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } header: {
                Text(L("settings.privacy.title"))
            }
        }
        .formStyle(.grouped)
        .frame(width: 500, height: 520)
    }

    private func thresholdSlider(title: String, value: Binding<Double>, range: ClosedRange<Double>, suffix: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue))\(suffix)").monospacedDigit().foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 1)
        }
    }
}
