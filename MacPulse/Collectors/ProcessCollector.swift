import Foundation
import Darwin

final class ProcessCollector {
    private var previousCPU: [Int32: Double] = [:]
    private var previousDate: Date?

    func sample() -> (processes: [ProcessStats], count: Int) {
        let capacity = Int(proc_listallpids(nil, 0)) + 64
        guard capacity > 0 else { return ([], 0) }
        var pids = [pid_t](repeating: 0, count: capacity)
        let bytes = pids.withUnsafeMutableBytes { buffer in
            proc_listallpids(buffer.baseAddress, Int32(buffer.count))
        }
        guard bytes > 0 else { return ([], 0) }
        let count = Int(bytes) / MemoryLayout<pid_t>.stride

        let now = Date()
        let elapsed = previousDate.map { max(0.1, now.timeIntervalSince($0)) } ?? 1
        var currentCPU: [Int32: Double] = [:]
        var results: [ProcessStats] = []
        results.reserveCapacity(count)

        for pid in pids.prefix(count) where pid > 0 {
            var taskInfo = proc_taskinfo()
            let size = Int32(MemoryLayout<proc_taskinfo>.stride)
            let result = proc_pidinfo(pid, Int32(PROC_PIDTASKINFO), 0, &taskInfo, size)
            guard result == size else { continue }

            var nameBuffer = [CChar](repeating: 0, count: 256)
            let nameLength = nameBuffer.withUnsafeMutableBytes { buffer in
                proc_name(pid, buffer.baseAddress, UInt32(buffer.count))
            }
            let name = nameLength > 0
                ? String(decoding: nameBuffer.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
                : "PID \(pid)"

            let cpuSeconds = Double(taskInfo.pti_total_user + taskInfo.pti_total_system) / 1_000_000_000
            currentCPU[pid] = cpuSeconds
            let delta = max(0, cpuSeconds - (previousCPU[pid] ?? cpuSeconds))
            let cpuPercent = delta / elapsed * 100
            let memory = UInt64(taskInfo.pti_resident_size)
            results.append(ProcessStats(pid: pid, name: name, cpuPercent: cpuPercent, memoryBytes: memory))
        }

        previousCPU = currentCPU
        previousDate = now
        let topCPU = results.sorted { $0.cpuPercent > $1.cpuPercent }.prefix(5)
        let topMemory = results.sorted { $0.memoryBytes > $1.memoryBytes }.prefix(5)
        var merged: [Int32: ProcessStats] = [:]
        for item in topCPU { merged[item.pid] = item }
        for item in topMemory { merged[item.pid] = item }
        let top = merged.values.sorted {
            $0.cpuPercent == $1.cpuPercent ? $0.memoryBytes > $1.memoryBytes : $0.cpuPercent > $1.cpuPercent
        }
        return (Array(top.prefix(10)), count)
    }
}
