import Foundation
import IOKit
import Metal

final class GPUCollector {
    private let device = MTLCreateSystemDefaultDevice()

    func sample() -> GPUStats {
        var stats = GPUStats()
        stats.model = device?.name
        stats.memoryTotal = device.map { UInt64($0.recommendedMaxWorkingSetSize) }

        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return stats
        }
        defer { IOObjectRelease(iterator) }

        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let unmanaged = IORegistryEntryCreateCFProperty(service, "PerformanceStatistics" as CFString, kCFAllocatorDefault, 0),
                  let dictionary = unmanaged.takeRetainedValue() as? [String: Any] else { continue }

            if let utilization = dictionary["Device Utilization %"] as? NSNumber {
                stats.usage = min(1, max(0, utilization.doubleValue / 100))
            } else if let utilization = dictionary["GPU Utilization %"] as? NSNumber {
                stats.usage = min(1, max(0, utilization.doubleValue / 100))
            }
            if let memory = dictionary["In use system memory"] as? NSNumber {
                stats.memoryUsed = memory.uint64Value
            } else if let memory = dictionary["Alloc system memory"] as? NSNumber {
                stats.memoryUsed = memory.uint64Value
            }
            break
        }

        if let cores = intProperty("gpu-core-count") {
            stats.coreCount = cores
        } else if let cores = sysctlInt("hw.gpu.corecount") {
            stats.coreCount = cores
        }
        return stats
    }

    private func intProperty(_ name: String) -> Int? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOAccelerator"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }
        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let unmanaged = IORegistryEntryCreateCFProperty(service, name as CFString, kCFAllocatorDefault, 0),
                  let number = unmanaged.takeRetainedValue() as? NSNumber else { continue }
            return number.intValue
        }
        return nil
    }

    private func sysctlInt(_ name: String) -> Int? {
        var value: Int32 = 0
        var size = MemoryLayout<Int32>.size
        guard sysctlbyname(name, &value, &size, nil, 0) == 0, value > 0 else { return nil }
        return Int(value)
    }
}
