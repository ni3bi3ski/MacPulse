import Foundation
import Darwin

final class CPUCollector {
    private var previousTicks: [[UInt32]] = []
    private let coreCount = ProcessInfo.processInfo.processorCount
    private let brand: String = {
        var size = 0
        sysctlbyname("machdep.cpu.brand_string", nil, &size, nil, 0)
        guard size > 0 else { return "Apple Silicon" }
        var chars = [CChar](repeating: 0, count: size)
        sysctlbyname("machdep.cpu.brand_string", &chars, &size, nil, 0)
        return String(decoding: chars.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
    }()

    func sample() -> CPUStats {
        var stats = CPUStats()
        stats.brand = brand
        stats.coreCount = coreCount
        stats.performanceCores = intSysctl("hw.perflevel0.logicalcpu")
        stats.efficiencyCores = intSysctl("hw.perflevel1.logicalcpu")
        stats.frequencyMHz = doubleSysctl("hw.cpufrequency").map { $0 / 1_000_000 }
        stats.loadAverage = Self.loadAverage()

        var cpuInfo: processor_info_array_t?
        var infoCount: mach_msg_type_number_t = 0
        var cpuCount: natural_t = 0
        let result = host_processor_info(mach_host_self(), PROCESSOR_CPU_LOAD_INFO, &cpuCount, &cpuInfo, &infoCount)
        guard result == KERN_SUCCESS, let cpuInfo else { return stats }

        defer {
            let size = vm_size_t(infoCount) * vm_size_t(MemoryLayout<integer_t>.stride)
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: cpuInfo), size)
        }

        let states = Int(CPU_STATE_MAX)
        let count = Int(cpuCount)
        var current: [[UInt32]] = []
        var perCore: [Double] = []
        var totalUser: Double = 0
        var totalSystem: Double = 0
        var totalIdle: Double = 0
        var totalAll: Double = 0

        for core in 0..<count {
            let offset = core * states
            let user = UInt32(cpuInfo[offset + Int(CPU_STATE_USER)])
            let system = UInt32(cpuInfo[offset + Int(CPU_STATE_SYSTEM)])
            let idle = UInt32(cpuInfo[offset + Int(CPU_STATE_IDLE)])
            let nice = UInt32(cpuInfo[offset + Int(CPU_STATE_NICE)])
            current.append([user, system, idle, nice])

            var usage = 0.0
            if core < previousTicks.count {
                let prev = previousTicks[core]
                let dUser = Double(user &- prev[0])
                let dSystem = Double(system &- prev[1])
                let dIdle = Double(idle &- prev[2])
                let dNice = Double(nice &- prev[3])
                let total = dUser + dSystem + dIdle + dNice
                if total > 0 { usage = 1 - dIdle / total }
                totalUser += dUser
                totalSystem += dSystem
                totalIdle += dIdle
                totalAll += total
            } else {
                totalAll += Double(user + system + idle + nice)
            }
            perCore.append(max(0, min(1, usage)))
        }

        previousTicks = current
        stats.perCore = perCore
        stats.totalUsage = totalAll > 0 ? 1 - totalIdle / totalAll : (perCore.isEmpty ? 0 : perCore.reduce(0, +) / Double(perCore.count))
        if totalAll > 0 {
            stats.user = totalUser / totalAll
            stats.system = totalSystem / totalAll
            stats.idle = totalIdle / totalAll
        }
        return stats
    }

    private func intSysctl(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, value > 0 else { return nil }
        return Int(value)
    }

    private func doubleSysctl(_ name: String) -> Double? {
        var value: UInt64 = 0
        var size = MemoryLayout<UInt64>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, value > 0 else { return nil }
        return Double(value)
    }

    static func loadAverage() -> [Double] {
        var loads = [Double](repeating: 0, count: 3)
        guard getloadavg(&loads, 3) == 3 else { return loads }
        return loads
    }
}
