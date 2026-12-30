import Foundation
import Darwin

final class SystemInfoCollector {
    func sample() -> SystemStats {
        var stats = SystemStats()
        stats.uptime = ProcessInfo.processInfo.systemUptime
        stats.macOSVersion = ProcessInfo.processInfo.operatingSystemVersionString
        stats.model = sysctlString("hw.model") ?? "Mac"
        stats.loadAverage = CPUCollector.loadAverage()
        return stats
    }

    private func sysctlString(_ name: String) -> String? {
        var size = 0
        guard sysctlbyname(name, nil, &size, nil, 0) == 0, size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        guard sysctlbyname(name, &buffer, &size, nil, 0) == 0 else { return nil }
        return String(cString: buffer)
    }
}
