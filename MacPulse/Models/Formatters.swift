import Foundation

enum Format {
    static func bytes(_ value: UInt64?) -> String {
        guard let value else { return L("unavailable") }
        return byteFormatter().string(fromByteCount: Int64(clamping: value))
    }

    static func rate(_ value: Double) -> String {
        byteFormatter().string(fromByteCount: Int64(max(0, value))) + "/s"
    }

    private static func byteFormatter() -> ByteCountFormatter {
        let formatter = ByteCountFormatter()
        formatter.countStyle = .memory
        formatter.allowedUnits = [.useKB, .useMB, .useGB, .useTB]
        formatter.includesUnit = true
        formatter.isAdaptive = true
        return formatter
    }

    static func percent(_ value: Double, decimals: Int = 0) -> String {
        String(format: "%.\(decimals)f%%", value * 100)
    }

    static func celsius(_ value: Double?) -> String {
        guard let value else { return L("unavailable") }
        return String(format: "%.1f °C", value)
    }

    static func megahertz(_ value: Double?) -> String {
        guard let value, value > 0 else { return L("unavailable") }
        if value >= 1000 {
            return String(format: "%.2f GHz", value / 1000)
        }
        return String(format: "%.0f MHz", value)
    }

    static func uptime(_ interval: TimeInterval) -> String {
        let total = Int(interval)
        let days = total / 86_400
        let hours = (total % 86_400) / 3_600
        let minutes = (total % 3_600) / 60
        if days > 0 { return "\(days)d \(hours)h \(minutes)m" }
        return "\(hours)h \(minutes)m"
    }

    static func power(_ watts: Double?) -> String {
        guard let watts else { return L("unavailable") }
        return String(format: "%.1f W", watts)
    }
}

func L(_ key: String) -> String {
    NSLocalizedString(key, comment: "")
}

func decodeCString(_ buffer: [CChar]) -> String {
    let end = buffer.firstIndex(of: 0) ?? buffer.count
    return String(decoding: buffer[..<end].map { UInt8(bitPattern: $0) }, as: UTF8.self)
}
