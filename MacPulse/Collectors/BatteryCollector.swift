import Foundation
import IOKit
import IOKit.ps

final class BatteryCollector {
    func sample() -> BatteryStats {
        var stats = BatteryStats()
        guard let info = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
              let sources = IOPSCopyPowerSourcesList(info)?.takeRetainedValue() as? [CFTypeRef] else {
            return stats
        }

        for source in sources {
            guard let description = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any] else { continue }
            guard let type = description[kIOPSTypeKey] as? String, type == kIOPSInternalBatteryType else { continue }
            stats.isPresent = true
            let current = description[kIOPSCurrentCapacityKey] as? Int ?? 0
            let maximum = description[kIOPSMaxCapacityKey] as? Int ?? 100
            stats.level = maximum > 0 ? Double(current) / Double(maximum) : 0
            stats.isCharging = description[kIOPSIsChargingKey] as? Bool ?? false
            if let minutes = description[kIOPSTimeToEmptyKey] as? Int, minutes > 0 {
                stats.timeRemainingMinutes = minutes
            }
            if stats.isCharging, let minutes = description[kIOPSTimeToFullChargeKey] as? Int, minutes > 0 {
                stats.timeRemainingMinutes = minutes
            }
            break
        }

        if stats.isPresent, let battery = smartBatteryProperties() {
            let design = battery["DesignCapacity"] as? Int ?? 0
            let maxCapacity = battery["MaxCapacity"] as? Int ?? 0
            if design > 0, maxCapacity > 0 {
                stats.healthPercent = min(1, Double(maxCapacity) / Double(design))
            }
            stats.cycleCount = battery["CycleCount"] as? Int
            if let temperature = battery["Temperature"] as? Int, temperature > 0 {
                stats.temperature = Double(temperature) / 10 - 273.15
            }
            if let voltage = battery["Voltage"] as? Int, voltage > 0 {
                stats.voltage = Double(voltage) / 1000
            }
            if let amperage = battery["Amperage"] as? Int {
                stats.amperage = Double(amperage) / 1000
            }
            if let voltage = stats.voltage, let amperage = stats.amperage {
                stats.powerWatts = abs(voltage * amperage)
            }
        }
        return stats
    }

    private func smartBatteryProperties() -> [String: Any]? {
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        guard service != 0 else { return nil }
        defer { IOObjectRelease(service) }
        var unmanaged: Unmanaged<CFMutableDictionary>?
        guard IORegistryEntryCreateCFProperties(service, &unmanaged, kCFAllocatorDefault, 0) == KERN_SUCCESS,
              let dictionary = unmanaged?.takeRetainedValue() as? [String: Any] else { return nil }
        return dictionary
    }
}
