import SwiftUI
import AppKit

struct MenuBarLabel: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "waveform.path.ecg")
            if settings.menuBarMetrics, let snapshot = store.snapshot {
                Text("\(Int(snapshot.cpu.totalUsage * 100))% · \(Int(snapshot.memory.usageFraction * 100))%")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
            }
        }
        .accessibilityLabel(L("menubar.label"))
        .accessibilityValue(store.snapshot.map { "CPU \(Int($0.cpu.totalUsage * 100))%, RAM \(Int($0.memory.usageFraction * 100))%" } ?? L("loading"))
    }
}

struct MenuBarView: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(\.openWindow) private var openWindow

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Label("MacPulse", systemImage: "waveform.path.ecg.rectangle.fill")
                    .font(.headline)
                Spacer()
                StatusDot(color: store.isRunning ? .green : .red)
            }

            if let snapshot = store.snapshot {
                HStack(spacing: 10) {
                    MiniGauge(title: "CPU", value: snapshot.cpu.totalUsage, color: Thresholds.level(for: snapshot.cpu.totalUsage).color)
                    MiniGauge(title: "RAM", value: snapshot.memory.usageFraction, color: Thresholds.level(for: snapshot.memory.usageFraction).color)
                }
                Grid(alignment: .leading, horizontalSpacing: 16, verticalSpacing: 5) {
                    GridRow {
                        Text(L("network.download")).foregroundStyle(.secondary)
                        Text(Format.rate(snapshot.network.downloadBytesPerSecond)).monospacedDigit()
                    }
                    GridRow {
                        Text(L("network.upload")).foregroundStyle(.secondary)
                        Text(Format.rate(snapshot.network.uploadBytesPerSecond)).monospacedDigit()
                    }
                    GridRow {
                        Text(L("thermal.cpu")).foregroundStyle(.secondary)
                        Text(Format.celsius(snapshot.thermal.cpuTemperature)).monospacedDigit()
                    }
                    GridRow {
                        Text(L("uptime")).foregroundStyle(.secondary)
                        Text(Format.uptime(snapshot.system.uptime)).monospacedDigit()
                    }
                }
                .font(.caption)
            } else {
                ProgressView().controlSize(.small)
            }

            Divider()
            HStack {
                Button(L("open.dashboard")) {
                    openWindow(id: "main")
                    NSApp.activate(ignoringOtherApps: true)
                }
                SettingsLink {
                    Text(L("settings"))
                }
                Spacer()
                Button(L("quit")) { NSApp.terminate(nil) }
            }
            .buttonStyle(.borderless)
            .font(.caption)

            Button {
                HistoryExporter.presentExport(points: store.archive)
            } label: {
                Label("Eksport CSV", systemImage: "square.and.arrow.down")
            }
            .buttonStyle(.borderless)
            .font(.caption)
            .disabled(store.archive.isEmpty)
        }
        .padding(14)
        .frame(width: 300)
    }
}

struct MiniGauge: View {
    let title: String
    let value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(title).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text(Format.percent(value)).font(.caption.monospacedDigit().weight(.semibold)).foregroundStyle(color)
            }
            UsageBar(value: value, color: color, height: 6)
        }
        .padding(10)
        .background(.white.opacity(0.05), in: RoundedRectangle(cornerRadius: 10))
    }
}
