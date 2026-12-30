import Foundation

final class ThermalCollector {
    private let smc = SMCReader()

    func sample() -> ThermalStats {
        var stats = ThermalStats()
        stats.cpuTemperature = temperature(keys: ["TC0P", "TC0D", "Tp09", "Tp0T"])
        stats.gpuTemperature = temperature(keys: ["TG0P", "Tg05", "TG0D"])
        stats.fanRPM = fanSpeeds()
        switch ProcessInfo.processInfo.thermalState {
        case .fair: stats.thermalState = "fair"
        case .serious: stats.thermalState = "serious"
        case .critical: stats.thermalState = "critical"
        default: stats.thermalState = "nominal"
        }
        stats.isThrottling = ProcessInfo.processInfo.thermalState == .serious || ProcessInfo.processInfo.thermalState == .critical
        return stats
    }

    private func temperature(keys: [String]) -> Double? {
        for key in keys {
            guard let value = smc?.read(key: key), value.bytes.count >= 2 else { continue }
            let raw = Int16(bitPattern: UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1]))
            let celsius = Double(raw) / 256
            if celsius > 0, celsius < 130 { return celsius }
        }
        return nil
    }

    private func fanSpeeds() -> [Double] {
        var fans: [Double] = []
        for index in 0..<4 {
            guard let value = smc?.read(key: "F\(index)Ac"), value.bytes.count >= 2 else { break }
            let raw = UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1])
            let rpm = Double(raw) / 4
            if rpm >= 0 { fans.append(rpm) }
        }
        return fans
    }
}
