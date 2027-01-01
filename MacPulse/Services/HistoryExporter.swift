import Foundation
import AppKit

enum HistoryExporter {
    static func csv(from points: [HistoryPoint]) -> String {
        var lines = ["timestamp,cpu,memory,download_bytes_per_s,upload_bytes_per_s,cpu_temperature,gpu_temperature"]
        let formatter = ISO8601DateFormatter()
        for point in points {
            let cpu = String(format: "%.3f", point.cpu)
            let memory = String(format: "%.3f", point.memory)
            let down = String(format: "%.0f", point.download)
            let up = String(format: "%.0f", point.upload)
            let cpuTemp = point.cpuTemperature.map { String(format: "%.1f", $0) } ?? ""
            let gpuTemp = point.gpuTemperature.map { String(format: "%.1f", $0) } ?? ""
            lines.append("\(formatter.string(from: point.date)),\(cpu),\(memory),\(down),\(up),\(cpuTemp),\(gpuTemp)")
        }
        return lines.joined(separator: "\n")
    }

    @MainActor
    static func presentExport(points: [HistoryPoint]) {
        guard !points.isEmpty else { return }
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "MacPulse-history.csv"
        panel.canCreateDirectories = true
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try csv(from: points).write(to: url, atomically: true, encoding: .utf8)
        } catch {
            let alert = NSAlert()
            alert.messageText = "Nie udało się zapisać pliku"
            alert.informativeText = error.localizedDescription
            alert.alertStyle = .warning
            alert.runModal()
        }
    }
}
