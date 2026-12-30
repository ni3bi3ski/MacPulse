import SwiftUI

struct CPUCard: View {
    let stats: CPUStats
    let history: [HistoryPoint]

    var body: some View {
        GlassCard(accent: Thresholds.level(for: stats.totalUsage).color) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("cpu.title"), icon: "cpu", subtitle: stats.brand, accent: Thresholds.level(for: stats.totalUsage).color)
                HStack(alignment: .firstTextBaseline) {
                    MetricValue(value: Format.percent(stats.totalUsage), caption: L("cpu.total"), color: Thresholds.level(for: stats.totalUsage).color)
                    Spacer()
                    Text("\(stats.coreCount) \(L("cores"))")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Sparkline(values: history.map(\.cpu), color: Thresholds.level(for: stats.totalUsage).color)
                HStack(spacing: 12) {
                    MiniStat(label: L("cpu.user"), value: Format.percent(stats.user))
                    MiniStat(label: L("cpu.system"), value: Format.percent(stats.system))
                    MiniStat(label: L("cpu.idle"), value: Format.percent(stats.idle))
                }
                StatRow(label: L("cpu.frequency"), value: Format.megahertz(stats.frequencyMHz))
                if !stats.perCore.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(L("cpu.percore")).font(.caption).foregroundStyle(.secondary)
                        LazyVGrid(columns: [GridItem(.adaptive(minimum: 38), spacing: 6)], spacing: 6) {
                            ForEach(Array(stats.perCore.enumerated()), id: \.offset) { entry in
                                VStack(spacing: 3) {
                                    RoundedRectangle(cornerRadius: 2)
                                        .fill(Thresholds.level(for: entry.element).color)
                                        .frame(height: max(3, 24 * entry.element))
                                        .frame(maxHeight: 24, alignment: .bottom)
                                    Text("\(entry.offset)").font(.system(size: 8)).foregroundStyle(.tertiary)
                                }
                                .frame(height: 32, alignment: .bottom)
                                .accessibilityLabel("Core \(entry.offset)")
                                .accessibilityValue(Format.percent(entry.element))
                            }
                        }
                    }
                }
                if let p = stats.performanceCores, let e = stats.efficiencyCores {
                    StatRow(label: L("cpu.pecores"), value: "\(p) P / \(e) E")
                }
            }
        }
    }
}

struct MemoryCard: View {
    let stats: MemoryStats
    let history: [HistoryPoint]

    private var pressureColor: Color {
        switch stats.pressure {
        case "critical": return .red
        case "warning": return .orange
        default: return .green
        }
    }

    var body: some View {
        GlassCard(accent: Thresholds.level(for: stats.usageFraction).color) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("ram.title"), icon: "memorychip", subtitle: Format.bytes(stats.total), accent: Thresholds.level(for: stats.usageFraction).color)
                HStack(alignment: .firstTextBaseline) {
                    MetricValue(value: Format.bytes(stats.used), caption: L("ram.used"), color: Thresholds.level(for: stats.usageFraction).color)
                    Spacer()
                    Text(Format.percent(stats.usageFraction)).font(.title3.monospacedDigit()).foregroundStyle(.secondary)
                }
                UsageBar(value: stats.usageFraction)
                Sparkline(values: history.map(\.memory), color: Thresholds.level(for: stats.usageFraction).color)
                StatRow(label: L("ram.available"), value: Format.bytes(stats.available))
                StatRow(label: L("ram.wired"), value: Format.bytes(stats.wired))
                StatRow(label: L("ram.compressed"), value: Format.bytes(stats.compressed))
                StatRow(label: L("ram.swap"), value: "\(Format.bytes(stats.swapUsed)) / \(Format.bytes(stats.swapTotal))")
                HStack {
                    Text(L("ram.pressure")).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Pill(label: L("ram.pressure"), value: L("pressure.\(stats.pressure)"), color: pressureColor)
                }
            }
        }
    }
}

struct GPUCard: View {
    let stats: GPUStats

    var body: some View {
        GlassCard(accent: .purple) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("gpu.title"), icon: "display", subtitle: stats.model ?? L("unavailable"), accent: .purple)
                HStack(alignment: .firstTextBaseline) {
                    MetricValue(
                        value: stats.usage.map { Format.percent($0) } ?? L("unavailable"),
                        caption: L("gpu.usage"),
                        color: stats.usage.map { Thresholds.level(for: $0).color } ?? .secondary
                    )
                    Spacer()
                    if let cores = stats.coreCount {
                        Text("\(cores) \(L("gpu.cores"))").font(.caption).foregroundStyle(.secondary)
                    }
                }
                if let usage = stats.usage {
                    UsageBar(value: usage, color: Thresholds.level(for: usage).color)
                }
                StatRow(label: L("gpu.memory"), value: Format.bytes(stats.memoryUsed))
                StatRow(label: L("gpu.memory.total"), value: Format.bytes(stats.memoryTotal))
                StatRow(label: L("gpu.temperature"), value: Format.celsius(stats.temperature), valueColor: stats.temperature.map { Thresholds.temperatureLevel($0).color } ?? .secondary)
            }
        }
    }
}

struct NetworkCard: View {
    let stats: NetworkStats
    let history: [HistoryPoint]

    var body: some View {
        GlassCard(accent: .cyan) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("network.title"), icon: "network", subtitle: stats.isConnected ? L("network.connected") : L("network.disconnected"), accent: .cyan)
                HStack(spacing: 18) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("network.download")).font(.caption).foregroundStyle(.secondary)
                        Text(Format.rate(stats.downloadBytesPerSecond)).font(.title3.monospacedDigit().weight(.semibold)).foregroundStyle(.cyan)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(L("network.upload")).font(.caption).foregroundStyle(.secondary)
                        Text(Format.rate(stats.uploadBytesPerSecond)).font(.title3.monospacedDigit().weight(.semibold)).foregroundStyle(.pink)
                    }
                }
                NetworkChart(points: history)
                HStack {
                    Text(L("network.interfaces")).font(.caption).foregroundStyle(.secondary)
                    Spacer()
                    Text(stats.interfaces.joined(separator: ", ")).font(.caption.monospaced()).lineLimit(1)
                }
                StatRow(label: L("network.packets"), value: "↓ \(stats.receivedPackets) · ↑ \(stats.sentPackets)")
                if let ip = stats.publicIP {
                    StatRow(label: L("network.publicip"), value: ip)
                }
            }
        }
    }
}

struct DiskCard: View {
    let stats: DiskStats

    var body: some View {
        GlassCard(accent: .orange) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("disk.title"), icon: "internaldrive", subtitle: stats.volumeName, accent: .orange)
                HStack(alignment: .firstTextBaseline) {
                    MetricValue(value: Format.bytes(stats.free), caption: L("disk.free"), color: Thresholds.level(for: stats.usageFraction).color)
                    Spacer()
                    Text(Format.percent(stats.usageFraction)).font(.title3.monospacedDigit()).foregroundStyle(.secondary)
                }
                UsageBar(value: stats.usageFraction)
                StatRow(label: L("disk.used"), value: Format.bytes(stats.used))
                StatRow(label: L("disk.total"), value: Format.bytes(stats.total))
                Divider().opacity(0.4)
                StatRow(label: L("disk.read"), value: stats.readBytesPerSecond.map(Format.rate) ?? L("unavailable"))
                StatRow(label: L("disk.write"), value: stats.writeBytesPerSecond.map(Format.rate) ?? L("unavailable"))
                StatRow(label: L("disk.iops"), value: "R \(stats.readIOPS.map { String(format: "%.0f", $0) } ?? "—") · W \(stats.writeIOPS.map { String(format: "%.0f", $0) } ?? "—")")
                StatRow(label: "SMART", value: stats.smartStatus ?? L("unavailable"))
            }
        }
    }
}

struct BatteryCard: View {
    let stats: BatteryStats

    var body: some View {
        GlassCard(accent: .green) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("battery.title"), icon: "battery.75percent", subtitle: stats.isPresent ? (stats.isCharging ? L("battery.charging") : L("battery.discharging")) : L("unavailable"), accent: .green)
                if stats.isPresent {
                    HStack(alignment: .firstTextBaseline) {
                        MetricValue(value: Format.percent(stats.level), caption: L("battery.level"), color: Thresholds.batteryLevel(stats.level).color)
                        Spacer()
                        if stats.isCharging { Image(systemName: "bolt.fill").foregroundStyle(.green).font(.title2) }
                    }
                    UsageBar(value: stats.level, color: Thresholds.batteryLevel(stats.level).color)
                    StatRow(label: L("battery.health"), value: stats.healthPercent.map { Format.percent($0) } ?? L("unavailable"))
                    StatRow(label: L("battery.cycles"), value: stats.cycleCount.map(String.init) ?? L("unavailable"))
                    StatRow(label: L("battery.temperature"), value: Format.celsius(stats.temperature))
                    StatRow(label: L("battery.voltage"), value: stats.voltage.map { String(format: "%.2f V", $0) } ?? L("unavailable"))
                    StatRow(label: L("battery.power"), value: Format.power(stats.powerWatts))
                    StatRow(label: L("battery.time"), value: stats.timeRemainingMinutes.map { "\($0 / 60)h \($0 % 60)m" } ?? L("unavailable"))
                } else {
                    VStack(spacing: 8) {
                        Image(systemName: "battery.0percent")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                        Text(L("battery.none")).font(.headline)
                        Text(L("battery.none.description"))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            }
        }
    }
}

struct ThermalCard: View {
    let stats: ThermalStats
    let history: [HistoryPoint]

    private var stateColor: Color {
        switch stats.thermalState {
        case "critical": return .red
        case "serious": return .orange
        case "fair": return .yellow
        default: return .green
        }
    }

    var body: some View {
        GlassCard(accent: stateColor) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("thermal.title"), icon: "thermometer.medium", subtitle: stats.isThrottling ? L("thermal.throttling") : L("thermal.nominal"), accent: stateColor)
                HStack(spacing: 20) {
                    MetricValue(value: Format.celsius(stats.cpuTemperature), caption: L("thermal.cpu"), color: stats.cpuTemperature.map { Thresholds.temperatureLevel($0).color } ?? .secondary)
                    MetricValue(value: Format.celsius(stats.gpuTemperature), caption: L("thermal.gpu"), color: stats.gpuTemperature.map { Thresholds.temperatureLevel($0).color } ?? .secondary)
                }
                TemperatureChart(points: history)
                StatRow(label: L("thermal.state"), value: L("thermal.\(stats.thermalState)"), valueColor: stateColor)
                StatRow(label: L("thermal.fans"), value: stats.fanRPM.isEmpty ? L("unavailable") : stats.fanRPM.map { String(format: "%.0f RPM", $0) }.joined(separator: " · "))
                if stats.isThrottling {
                    Label(L("thermal.throttle.warning"), systemImage: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundStyle(.orange)
                }
            }
        }
    }
}

struct SystemCard: View {
    let stats: SystemStats
    let history: [HistoryPoint]

    var body: some View {
        GlassCard(accent: .blue) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("system.title"), icon: "desktopcomputer", subtitle: stats.model, accent: .blue)
                MetricValue(value: Format.uptime(stats.uptime), caption: L("system.uptime"))
                Sparkline(values: history.map(\.cpu), color: .blue, height: 42)
                StatRow(label: L("system.macos"), value: stats.macOSVersion)
                StatRow(label: L("system.load"), value: stats.loadAverage.map { String(format: "%.2f", $0) }.joined(separator: "  "))
                StatRow(label: L("system.processes"), value: "\(stats.processCount)")
                StatRow(label: L("system.corecount"), value: "\(ProcessInfo.processInfo.processorCount)")
            }
        }
    }
}

struct ProcessesCard: View {
    let processes: [ProcessStats]

    var body: some View {
        GlassCard(accent: .pink) {
            VStack(alignment: .leading, spacing: 12) {
                CardHeader(title: L("processes.title"), icon: "list.bullet.rectangle", subtitle: L("processes.subtitle"), accent: .pink)
                HStack(alignment: .top, spacing: 16) {
                    ProcessList(title: "CPU", processes: Array(processes.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5)), mode: .cpu)
                    Divider().opacity(0.3)
                    ProcessList(title: "RAM", processes: Array(processes.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(5)), mode: .memory)
                }
                if processes.isEmpty {
                    Text(L("unavailable")).foregroundStyle(.secondary).font(.caption)
                }
            }
        }
    }
}


struct ProcessList: View {
    enum Mode: Equatable { case cpu, memory }
    let title: String
    let processes: [ProcessStats]
    let mode: Mode

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(title)
                .font(.caption2.weight(.bold))
                .foregroundStyle(.secondary)
            ForEach(processes) { process in
                VStack(alignment: .leading, spacing: 2) {
                    Text(process.name)
                        .font(.caption)
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(mode == .cpu
                         ? String(format: "%.1f%% CPU", process.cpuPercent)
                         : Format.bytes(process.memoryBytes))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(process.name), PID \(process.pid)")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct MiniStat: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label).font(.caption2).foregroundStyle(.secondary)
            Text(value).font(.caption.monospacedDigit().weight(.semibold))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
