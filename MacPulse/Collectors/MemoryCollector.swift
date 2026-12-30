import Foundation
import Darwin

final class MemoryCollector {
    func sample() -> MemoryStats {
        var stats = MemoryStats()
        stats.total = ProcessInfo.processInfo.physicalMemory

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &vmStats) { pointer in
            pointer.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { rebound in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, rebound, &count)
            }
        }

        let pageSize = UInt64(sysconf(_SC_PAGESIZE))
        if result == KERN_SUCCESS {
            let active = UInt64(vmStats.active_count) * pageSize
            let inactive = UInt64(vmStats.inactive_count) * pageSize
            let wired = UInt64(vmStats.wire_count) * pageSize
            let compressed = UInt64(vmStats.compressor_page_count) * pageSize
            let free = UInt64(vmStats.free_count) * pageSize
            stats.wired = wired
            stats.compressed = compressed
            stats.used = min(stats.total, active + wired + compressed)
            stats.available = min(stats.total, free + inactive)
        }

        if let swap = swapUsage() {
            stats.swapUsed = swap.used
            stats.swapTotal = swap.total
        }
        stats.pressure = memoryPressure()
        return stats
    }

    private func swapUsage() -> (used: UInt64, total: UInt64)? {
        var usage = xsw_usage()
        var size = MemoryLayout<xsw_usage>.size
        guard sysctlbyname("vm.swapusage", &usage, &size, nil, 0) == 0 else { return nil }
        return (usage.xsu_used, usage.xsu_total)
    }

    private func memoryPressure() -> String {
        var level: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname("kern.memorystatus_vm_pressure_level", &level, &size, nil, 0) == 0 else {
            return "normal"
        }
        switch level {
        case 2: return "warning"
        case 4: return "critical"
        default: return "normal"
        }
    }
}
