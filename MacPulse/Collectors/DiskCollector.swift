import Foundation
import IOKit

final class DiskCollector {
    private var previousRead: UInt64 = 0
    private var previousWrite: UInt64 = 0
    private var previousReadOps: UInt64 = 0
    private var previousWriteOps: UInt64 = 0
    private var previousDate: Date?

    func sample() -> DiskStats {
        var stats = DiskStats()
        let root = URL(fileURLWithPath: "/")
        if let values = try? root.resourceValues(forKeys: [.volumeTotalCapacityKey, .volumeAvailableCapacityForImportantUsageKey, .volumeNameKey]) {
            stats.total = UInt64(max(0, values.volumeTotalCapacity ?? 0))
            stats.free = UInt64(max(0, values.volumeAvailableCapacityForImportantUsage ?? 0))
            stats.volumeName = values.volumeName ?? "Macintosh HD"
        }

        if let io = storageStatistics() {
            let now = Date()
            let elapsed = previousDate.map { max(0.2, now.timeIntervalSince($0)) } ?? 1
            if io.read >= previousRead {
                stats.readBytesPerSecond = Double(io.read - previousRead) / elapsed
            }
            if io.write >= previousWrite {
                stats.writeBytesPerSecond = Double(io.write - previousWrite) / elapsed
            }
            if io.readOps >= previousReadOps {
                stats.readIOPS = Double(io.readOps - previousReadOps) / elapsed
            }
            if io.writeOps >= previousWriteOps {
                stats.writeIOPS = Double(io.writeOps - previousWriteOps) / elapsed
            }
            previousRead = io.read
            previousWrite = io.write
            previousReadOps = io.readOps
            previousWriteOps = io.writeOps
            previousDate = now
        }
        stats.smartStatus = nil
        return stats
    }

    private func storageStatistics() -> (read: UInt64, write: UInt64, readOps: UInt64, writeOps: UInt64)? {
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("IOBlockStorageDriver"), &iterator) == KERN_SUCCESS else {
            return nil
        }
        defer { IOObjectRelease(iterator) }

        var read: UInt64 = 0
        var write: UInt64 = 0
        var readOps: UInt64 = 0
        var writeOps: UInt64 = 0
        var found = false

        while case let service = IOIteratorNext(iterator), service != 0 {
            defer { IOObjectRelease(service) }
            guard let unmanaged = IORegistryEntryCreateCFProperty(service, "Statistics" as CFString, kCFAllocatorDefault, 0) else { continue }
            guard let dictionary = unmanaged.takeRetainedValue() as? [String: Any] else { continue }
            found = true
            read &+= number(dictionary["Bytes (Read)"])
            write &+= number(dictionary["Bytes (Write)"])
            readOps &+= number(dictionary["Operations (Read)"])
            writeOps &+= number(dictionary["Operations (Write)"])
        }
        return found ? (read, write, readOps, writeOps) : nil
    }

    private func number(_ value: Any?) -> UInt64 {
        if let number = value as? NSNumber { return number.uint64Value }
        if let value = value as? UInt64 { return value }
        if let value = value as? Int { return UInt64(max(0, value)) }
        return 0
    }
}
