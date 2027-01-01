import Foundation
import IOKit

final class BluetoothCollector {
    func sample() -> BluetoothStats {
        var stats = BluetoothStats()
        var iterator: io_iterator_t = 0
        guard IOServiceGetMatchingServices(kIOMainPortDefault, IOServiceMatching("AppleDeviceManagementHIDEventService"), &iterator) == KERN_SUCCESS else {
            return stats
        }
        defer { IOObjectRelease(iterator) }

        var seen = Set<String>()
        var service = IOIteratorNext(iterator)
        while service != 0 {
            defer {
                IOObjectRelease(service)
                service = IOIteratorNext(iterator)
            }
            guard let name = stringProperty(service, "Product"),
                  let battery = intProperty(service, "BatteryPercent") else { continue }
            guard !seen.contains(name) else { continue }
            seen.insert(name)
            stats.devices.append(BluetoothDevice(name: name, battery: Double(battery)))
        }
        stats.devices.sort { $0.name < $1.name }
        return stats
    }

    private func stringProperty(_ service: io_object_t, _ key: String) -> String? {
        guard let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else { return nil }
        return value as? String
    }

    private func intProperty(_ service: io_object_t, _ key: String) -> Int? {
        guard let value = IORegistryEntryCreateCFProperty(service, key as CFString, kCFAllocatorDefault, 0)?.takeRetainedValue() else { return nil }
        if let number = value as? NSNumber { return number.intValue }
        return nil
    }
}
