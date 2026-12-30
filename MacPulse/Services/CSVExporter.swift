import Foundation
import AppKit
import UniformTypeIdentifiers

enum CSVExporter {
    static func csv(for snapshot: SystemSnapshot) -> String {
        var rows: [[String]] = [["section", "metric", "value", "unit"]]
        rows.append(["System", "timestamp", ISO8601DateFormatter().string(from: snapshot.timestamp), ""])
        rows.append(["CPU", "total_usage", String(format: "%.2f", snapshot.cpu.totalUsage * 100), "%"])
        rows.append(["CPU", "user", String(format: "%.2f", snapshot.cpu.user * 100), "%"])
        rows.append(["CPU", "system", String(format: "%.2f", snapshot.cpu.system * 100), "%"])
        rows.append(["CPU", "idle", String(format: "%.2f", snapshot.cpu.idle * 100), "%"])
        rows.append(["CPU", "cores", "\(snapshot.cpu.coreCount)", "count"])
        rows.append(["CPU", "frequency", snapshot.cpu.frequencyMHz.map { String(format: "%.0f", $0) } ?? "", "MHz"])
        rows.append(["GPU", "usage", snapshot.gpu.usage.map { String(format: "%.2f", $0 * 100) } ?? "", "%"])
        rows.append(["GPU", "memory_used", snapshot.gpu.memoryUsed.map(String.init) ?? "", "bytes"])
        rows.append(["GPU", "temperature", snapshot.gpu.temperature.map { String(format: "%.1f", $0) } ?? "", "C"])
        rows.append(["RAM", "used", "\(snapshot.memory.used)", "bytes"])
        rows.append(["RAM", "available", "\(snapshot.memory.available)", "bytes"])
        rows.append(["RAM", "swap_used", "\(snapshot.memory.swapUsed)", "bytes"])
        rows.append(["Disk", "read", snapshot.disk.readBytesPerSecond.map { String(format: "%.0f", $0) } ?? "", "B/s"])
        rows.append(["Disk", "write", snapshot.disk.writeBytesPerSecond.map { String(format: "%.0f", $0) } ?? "", "B/s"])
        rows.append(["Network", "download", String(format: "%.0f", snapshot.network.downloadBytesPerSecond), "B/s"])
        rows.append(["Network", "upload", String(format: "%.0f", snapshot.network.uploadBytesPerSecond), "B/s"])
        rows.append(["Battery", "level", snapshot.battery.isPresent ? String(format: "%.1f", snapshot.battery.level * 100) : "", "%"])
        rows.append(["Battery", "cycles", snapshot.battery.cycleCount.map(String.init) ?? "", "count"])
        rows.append(["Thermal", "cpu_temperature", snapshot.thermal.cpuTemperature.map { String(format: "%.1f", $0) } ?? "", "C"])
        rows.append(["Thermal", "gpu_temperature", snapshot.thermal.gpuTemperature.map { String(format: "%.1f", $0) } ?? "", "C"])
        rows.append(["Thermal", "fans", snapshot.thermal.fanRPM.map { String(format: "%.0f", $0) }.joined(separator: "|"), "RPM"])

        for process in snapshot.processes {
            rows.append(["Process", process.name, String(format: "%.1f", process.cpuPercent), "%"])
        }
        return rows.map { $0.map(escape).joined(separator: ",") }.joined(separator: "\n")
    }

    @MainActor
    static func export(_ snapshot: SystemSnapshot) {
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.commaSeparatedText]
        panel.nameFieldStringValue = "MacPulse-\(Date().formatted(date: .numeric, time: .shortened).replacingOccurrences(of: "/", with: "-")).csv"
        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            try csv(for: snapshot).write(to: url, atomically: true, encoding: .utf8)
        } catch {
            let alert = NSAlert()
            alert.alertStyle = .warning
            alert.messageText = L("export.failed")
            alert.informativeText = error.localizedDescription
            alert.runModal()
        }
    }

    private static func escape(_ value: String) -> String {
        guard value.contains(",") || value.contains("\"") || value.contains("\n") else { return value }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }
}
