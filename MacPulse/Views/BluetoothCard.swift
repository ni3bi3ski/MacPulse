import SwiftUI

struct BluetoothCard: View {
    let stats: BluetoothStats

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Bluetooth", systemImage: "dot.radiowaves.left.and.right")
                .font(.headline)
                .foregroundStyle(.blue)

            if stats.devices.isEmpty {
                Text("Brak podłączonych urządzeń Bluetooth z odczytem baterii.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(stats.devices) { device in
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 8) {
                            Image(systemName: icon(for: device.battery))
                                .foregroundStyle(color(for: device.battery))
                            Text(device.name)
                                .lineLimit(1)
                            Spacer()
                            Text("\(Int(device.battery))%")
                                .monospacedDigit()
                                .foregroundStyle(color(for: device.battery))
                        }
                        .font(.footnote)
                        ProgressView(value: min(1, max(0, device.battery / 100)))
                            .tint(color(for: device.battery))
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.blue.opacity(0.2), lineWidth: 1)
        )
    }

    private func color(for battery: Double) -> Color {
        if battery <= 20 { return .red }
        if battery <= 40 { return .orange }
        return .green
    }

    private func icon(for battery: Double) -> String {
        if battery <= 20 { return "battery.25percent" }
        if battery <= 50 { return "battery.50percent" }
        if battery <= 75 { return "battery.75percent" }
        return "battery.100percent"
    }
}
