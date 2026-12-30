import Foundation
import Darwin

final class ThermalCollector {
    private let smc = SMCReader()

    private let cpuKeys = [
        "Tp09", "Tp0T", "Tp01", "Tp05", "Tp0D", "Tp0b",
        "TC0P", "TC0D", "TC0E", "TC0F", "TC0H"
    ]
    private let gpuKeys = [
        "Tg05", "Tg0D", "Tg0L", "Tg0P",
        "TG0P", "TG0D"
    ]

    func sample() -> ThermalStats {
        var stats = ThermalStats()
        stats.cpuTemperature = averageTemperature(keys: cpuKeys)
        stats.gpuTemperature = averageTemperature(keys: gpuKeys)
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

    private func averageTemperature(keys: [String]) -> Double? {
        let values = keys.compactMap { key -> Double? in
            guard let value = smc?.read(key: key),
                  let temperature = decodeTemperature(value),
                  temperature > 0, temperature < 130 else { return nil }
            return temperature
        }
        guard !values.isEmpty else { return nil }
        return values.reduce(0, +) / Double(values.count)
    }

    private func decodeTemperature(_ value: SMCValue) -> Double? {
        switch value.dataType {
        case "flt ":
            guard value.bytes.count >= 4 else { return nil }
            let bits = UInt32(value.bytes[0])
                | (UInt32(value.bytes[1]) << 8)
                | (UInt32(value.bytes[2]) << 16)
                | (UInt32(value.bytes[3]) << 24)
            return Double(Float(bitPattern: bits))

        case "sp78":
            guard value.bytes.count >= 2 else { return nil }
            let raw = Int16(bitPattern: UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1]))
            return Double(raw) / 256

        case "fpe2":
            guard value.bytes.count >= 2 else { return nil }
            let raw = UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1])
            return Double(raw) / 4

        default:
            guard value.bytes.count >= 2 else { return nil }
            let raw = Int16(bitPattern: UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1]))
            let decoded = Double(raw) / 256
            return decoded > 0 && decoded < 130 ? decoded : nil
        }
    }

    private func fanSpeeds() -> [Double] {
        var fans: [Double] = []
        for index in 0..<4 {
            guard let value = smc?.read(key: "F\(index)Ac") else { break }
            let rpm: Double?
            if value.dataType == "flt ", value.bytes.count >= 4 {
                let bits = UInt32(value.bytes[0])
                    | (UInt32(value.bytes[1]) << 8)
                    | (UInt32(value.bytes[2]) << 16)
                    | (UInt32(value.bytes[3]) << 24)
                rpm = Double(Float(bitPattern: bits))
            } else if value.bytes.count >= 2 {
                let raw = UInt16(value.bytes[0]) << 8 | UInt16(value.bytes[1])
                rpm = Double(raw) / 4
            } else {
                rpm = nil
            }
            if let rpm, rpm >= 0 { fans.append(rpm) }
        }
        return fans
    }
}
