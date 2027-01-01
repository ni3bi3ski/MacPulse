import SwiftUI
import Charts

struct MobileDashboardView: View {
    @Environment(RemoteClient.self) private var client
    let snapshot: RemoteSnapshot

    private let columns = [GridItem(.adaptive(minimum: 320), spacing: 14)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    header
                    LazyVGrid(columns: columns, spacing: 14) {
                        cpuCard
                        memoryCard
                        if snapshot.gpu.usage != nil { gpuCard }
                        networkCard
                        diskCard
                        if snapshot.battery.isPresent { batteryCard }
                        thermalCard
                    }
                }
                .padding(16)
            }
            .navigationTitle(snapshot.deviceName)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button("Rozłącz", systemImage: "xmark.circle", role: .destructive) {
                            client.disconnect()
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                Circle()
                    .fill(isLive ? Color.green : Color.orange)
                    .frame(width: 9, height: 9)
                Text(statusText)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
            Text("\(snapshot.model) · macOS \(snapshot.macOSVersion) · działa \(Fmt.uptime(snapshot.uptime))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var isLive: Bool {
        if case .connected = client.status { return true }
        return false
    }

    private var statusText: String {
        switch client.status {
        case .connected: return "Na żywo"
        case .connecting(let name): return "Łączenie z \(name)…"
        case .failed(let message): return message
        default: return "Rozłączono"
        }
    }

    private var cpuCard: some View {
        MetricCard(title: "Procesor", icon: "cpu", tint: Fmt.level(snapshot.cpu.usage)) {
            BigValue(text: Fmt.percent(snapshot.cpu.usage), caption: snapshot.cpu.brand)
            Sparkline(values: snapshot.cpuHistory, tint: Fmt.level(snapshot.cpu.usage), upper: 1)
            InfoRow(label: "Użytkownik", value: Fmt.percent(snapshot.cpu.user))
            InfoRow(label: "System", value: Fmt.percent(snapshot.cpu.system))
            InfoRow(label: "Rdzenie", value: "\(snapshot.cpu.coreCount)")
        }
    }

    private var memoryCard: some View {
        let total = max(1, Double(snapshot.memory.total))
        let fraction = Double(snapshot.memory.used) / total
        return MetricCard(title: "Pamięć RAM", icon: "memorychip", tint: Fmt.level(fraction)) {
            BigValue(text: Fmt.bytes(snapshot.memory.used), caption: "z \(Fmt.bytes(snapshot.memory.total)) · \(Fmt.percent(fraction))")
            UsageBar(value: fraction, tint: Fmt.level(fraction))
            Sparkline(values: snapshot.memoryHistory, tint: Fmt.level(fraction), upper: 1)
            InfoRow(label: "Dostępna", value: Fmt.bytes(snapshot.memory.available))
            InfoRow(label: "Skompresowana", value: Fmt.bytes(snapshot.memory.compressed))
            InfoRow(label: "Swap", value: Fmt.bytes(snapshot.memory.swapUsed))
            InfoRow(label: "Ciśnienie pamięci", value: Fmt.pressure(snapshot.memory.pressure))
        }
    }

    private var gpuCard: some View {
        let usage = snapshot.gpu.usage ?? 0
        return MetricCard(title: "Grafika", icon: "display", tint: .purple) {
            BigValue(text: Fmt.percent(usage), caption: snapshot.gpu.model ?? "GPU")
            UsageBar(value: usage, tint: .purple)
            if let used = snapshot.gpu.memoryUsed {
                InfoRow(label: "Użyta pamięć", value: Fmt.bytes(used))
            }
        }
    }

    private var networkCard: some View {
        MetricCard(title: "Sieć", icon: "network", tint: .cyan) {
            HStack(alignment: .top, spacing: 24) {
                BigValue(text: Fmt.rate(snapshot.network.downloadBytesPerSecond), caption: "Pobieranie", size: 24)
                BigValue(text: Fmt.rate(snapshot.network.uploadBytesPerSecond), caption: "Wysyłanie", size: 24)
            }
            Sparkline(values: snapshot.downloadHistory, tint: .cyan, upper: max(1, snapshot.downloadHistory.max() ?? 1))
            InfoRow(label: "Status", value: snapshot.network.isConnected ? "Połączono" : "Brak połączenia")
        }
    }

    private var diskCard: some View {
        let total = max(1, Double(snapshot.disk.total))
        let used = total - Double(snapshot.disk.free)
        let fraction = used / total
        return MetricCard(title: "Dysk", icon: "internaldrive", tint: .orange) {
            BigValue(text: Fmt.bytes(snapshot.disk.free), caption: "wolne na \(snapshot.disk.name)")
            UsageBar(value: fraction, tint: Fmt.level(fraction))
            InfoRow(label: "Pojemność", value: Fmt.bytes(snapshot.disk.total))
            if let read = snapshot.disk.readBytesPerSecond {
                InfoRow(label: "Odczyt", value: Fmt.rate(read))
            }
            if let write = snapshot.disk.writeBytesPerSecond {
                InfoRow(label: "Zapis", value: Fmt.rate(write))
            }
        }
    }

    private var batteryCard: some View {
        let battery = snapshot.battery
        return MetricCard(title: "Bateria", icon: battery.isCharging ? "battery.100.bolt" : "battery.75percent", tint: .green) {
            BigValue(text: Fmt.percent(battery.level), caption: battery.isCharging ? "Ładowanie" : "Na baterii")
            UsageBar(value: battery.level, tint: .green)
            if let health = battery.healthPercent {
                InfoRow(label: "Kondycja", value: String(format: "%.0f%%", health))
            }
            if let cycles = battery.cycleCount {
                InfoRow(label: "Liczba cykli", value: "\(cycles)")
            }
            if let watts = battery.powerWatts {
                InfoRow(label: "Pobór mocy", value: String(format: "%.1f W", watts))
            }
            if let minutes = battery.timeRemainingMinutes, minutes > 0 {
                InfoRow(label: "Pozostały czas", value: "\(minutes / 60) h \(minutes % 60) min")
            }
        }
    }

    private var thermalCard: some View {
        let thermal = snapshot.thermal
        return MetricCard(title: "Termika", icon: "thermometer.medium", tint: Fmt.thermalColor(thermal.state)) {
            HStack(alignment: .top, spacing: 24) {
                BigValue(text: Fmt.celsius(thermal.cpuTemperature), caption: "CPU", size: 28)
                BigValue(text: Fmt.celsius(thermal.gpuTemperature), caption: "GPU", size: 28)
            }
            InfoRow(label: "Stan termiczny", value: Fmt.thermal(thermal.state))
            InfoRow(label: "Wentylatory", value: thermal.fanRPM.isEmpty ? "Niedostępne" : thermal.fanRPM.map { String(format: "%.0f RPM", $0) }.joined(separator: " · "))
            if thermal.isThrottling {
                Label("Throttling termiczny może obniżać wydajność", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(.orange)
            }
        }
    }
}

struct MetricCard<Content: View>: View {
    let title: String
    let icon: String
    var tint: Color = .cyan
    @ViewBuilder var content: Content

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label(title, systemImage: icon)
                .font(.headline)
                .foregroundStyle(tint)
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(tint.opacity(0.25), lineWidth: 1)
        )
    }
}

struct BigValue: View {
    let text: String
    var caption: String?
    var size: CGFloat = 34

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(text)
                .font(.system(size: size, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            if let caption {
                Text(caption)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

struct InfoRow: View {
    let label: String
    let value: String

    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit()
        }
        .font(.footnote)
    }
}

struct UsageBar: View {
    let value: Double
    var tint: Color

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.1))
                Capsule()
                    .fill(tint)
                    .frame(width: max(4, proxy.size.width * min(1, max(0, value))))
            }
        }
        .frame(height: 8)
    }
}

struct Sparkline: View {
    let values: [Double]
    var tint: Color
    var upper: Double

    var body: some View {
        Chart(Array(values.enumerated()), id: \.offset) { item in
            AreaMark(
                x: .value("t", item.offset),
                y: .value("v", item.element)
            )
            .foregroundStyle(tint.opacity(0.18))
            LineMark(
                x: .value("t", item.offset),
                y: .value("v", item.element)
            )
            .foregroundStyle(tint)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...max(upper, 0.0001))
        .frame(height: 56)
    }
}

enum Fmt {
    static func percent(_ value: Double) -> String {
        String(format: "%.0f%%", min(1, max(0, value)) * 100)
    }

    static func bytes(_ value: UInt64) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(clamping: value), countStyle: .memory)
    }

    static func rate(_ value: Double) -> String {
        ByteCountFormatter.string(fromByteCount: Int64(max(0, value)), countStyle: .binary) + "/s"
    }

    static func celsius(_ value: Double?) -> String {
        guard let value else { return "—" }
        return String(format: "%.0f °C", value)
    }

    static func uptime(_ seconds: Double) -> String {
        let total = Int(seconds)
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        if days > 0 { return "\(days) d \(hours) h" }
        return "\(hours) h \(minutes) min"
    }

    static func level(_ value: Double) -> Color {
        if value >= 0.9 { return .red }
        if value >= 0.75 { return .orange }
        return .green
    }

    static func pressure(_ value: String) -> String {
        switch value {
        case "warning": return "Ostrzeżenie"
        case "critical": return "Krytyczne"
        default: return "Normalne"
        }
    }

    static func thermal(_ value: String) -> String {
        switch value {
        case "fair": return "Podwyższone"
        case "serious": return "Poważne"
        case "critical": return "Krytyczne"
        default: return "Normalne"
        }
    }

    static func thermalColor(_ value: String) -> Color {
        switch value {
        case "fair": return .yellow
        case "serious": return .orange
        case "critical": return .red
        default: return .green
        }
    }
}
