import SwiftUI

struct AlertsCard: View {
    let entries: [AlertEntry]

    private var recent: [AlertEntry] {
        Array(entries.suffix(20).reversed())
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Alerty", systemImage: "bell.badge")
                .font(.headline)
                .foregroundStyle(.orange)

            if recent.isEmpty {
                Text("Brak przekroczonych progów.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else {
                ForEach(recent) { entry in
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: icon(for: entry.kind))
                            .foregroundStyle(.orange)
                            .frame(width: 18)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.message)
                                .font(.footnote)
                            Text(entry.date, format: .dateTime.day().month().hour().minute())
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(.orange.opacity(0.2), lineWidth: 1)
        )
    }

    private func icon(for kind: String) -> String {
        switch kind {
        case "CPU": return "cpu"
        case "RAM": return "memorychip"
        case "Temperatura": return "thermometer.high"
        default: return "exclamationmark.triangle"
        }
    }
}
