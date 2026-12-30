import Foundation
import Darwin

final class ThermalCollector {
    private let smc = SMCReader()
#if DEBUG
    private let hid = HIDTemperatureReader()
#endif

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

        let fallback = hidTemperatures()
        stats.cpuTemperature = averageTemperature(keys: cpuKeys) ?? fallback.cpu
        stats.gpuTemperature = averageTemperature(keys: gpuKeys) ?? fallback.gpu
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

    private func hidTemperatures() -> (cpu: Double?, gpu: Double?) {
#if DEBUG
        let readings = (hid?.readAll() ?? []).filter { reading in
            let name = reading.name.lowercased()
            return !name.contains("battery") && !name.contains("gas gauge")
        }
        let cpuReadings = readings.filter {
            let name = $0.name.lowercased()
            return name.contains("tdie") || name.contains("tdev") || name.contains("cpu")
        }
        let gpuReadings = readings.filter { $0.name.lowercased().contains("gpu") }
        let cpu = (cpuReadings.isEmpty ? readings : cpuReadings).map(\.celsius).max()
        let gpu = gpuReadings.map(\.celsius).max()
        return (cpu, gpu)
#else
        return (nil, nil)
#endif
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

#if DEBUG
private typealias HIDClientCreate = @convention(c) (CFAllocator?) -> UnsafeMutableRawPointer?
private typealias HIDClientSetMatching = @convention(c) (UnsafeMutableRawPointer?, CFDictionary?) -> Void
private typealias HIDClientCopyServices = @convention(c) (UnsafeMutableRawPointer?) -> Unmanaged<CFArray>?
private typealias HIDServiceCopyEvent = @convention(c) (UnsafeMutableRawPointer?, Int64, Int32, Int64) -> UnsafeMutableRawPointer?
private typealias HIDServiceCopyProperty = @convention(c) (UnsafeMutableRawPointer?, CFString) -> Unmanaged<CFTypeRef>?
private typealias HIDEventGetFloat = @convention(c) (UnsafeMutableRawPointer?, Int32) -> Double
private typealias CFReleaseFunction = @convention(c) (UnsafeRawPointer?) -> Void

final class HIDTemperatureReader {
    struct Reading {
        let name: String
        let celsius: Double
    }

    private let handle: UnsafeMutableRawPointer
    private let createClient: HIDClientCreate
    private let setMatching: HIDClientSetMatching
    private let copyServices: HIDClientCopyServices
    private let copyEvent: HIDServiceCopyEvent
    private let copyProperty: HIDServiceCopyProperty
    private let getFloat: HIDEventGetFloat
    private let releaseObject: CFReleaseFunction

    init?() {
        guard let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW) else { return nil }
        guard let create = dlsym(handle, "IOHIDEventSystemClientCreate"),
              let matching = dlsym(handle, "IOHIDEventSystemClientSetMatching"),
              let services = dlsym(handle, "IOHIDEventSystemClientCopyServices"),
              let event = dlsym(handle, "IOHIDServiceClientCopyEvent"),
              let property = dlsym(handle, "IOHIDServiceClientCopyProperty"),
              let float = dlsym(handle, "IOHIDEventGetFloatValue"),
              let release = dlsym(UnsafeMutableRawPointer(bitPattern: -2), "CFRelease") else {
            dlclose(handle)
            return nil
        }
        self.handle = handle
        self.createClient = unsafeBitCast(create, to: HIDClientCreate.self)
        self.setMatching = unsafeBitCast(matching, to: HIDClientSetMatching.self)
        self.copyServices = unsafeBitCast(services, to: HIDClientCopyServices.self)
        self.copyEvent = unsafeBitCast(event, to: HIDServiceCopyEvent.self)
        self.copyProperty = unsafeBitCast(property, to: HIDServiceCopyProperty.self)
        self.getFloat = unsafeBitCast(float, to: HIDEventGetFloat.self)
        self.releaseObject = unsafeBitCast(release, to: CFReleaseFunction.self)
    }

    deinit { dlclose(handle) }

    func readAll() -> [Reading] {
        guard let client = createClient(kCFAllocatorDefault) else { return [] }
        defer { releaseObject(UnsafeRawPointer(client)) }

        let matching: [String: Any] = [
            "PrimaryUsagePage": 0xff00,
            "PrimaryUsage": 5
        ]
        setMatching(client, matching as CFDictionary)
        guard let services = copyServices(client)?.takeRetainedValue() else { return [] }

        var readings: [Reading] = []
        for index in 0..<CFArrayGetCount(services) {
            guard let rawService = CFArrayGetValueAtIndex(services, index) else { continue }
            let service = UnsafeMutableRawPointer(mutating: rawService)

            var name = "PMU sensor \(index)"
            if let property = copyProperty(service, "Product" as CFString)?.takeRetainedValue(),
               let string = property as? String {
                name = string
            }

            guard let event = copyEvent(service, 15, 0, 0) else { continue }
            let celsius = getFloat(event, 15 << 16)
            releaseObject(UnsafeRawPointer(event))

            if celsius > 0, celsius < 130 {
                readings.append(Reading(name: name, celsius: celsius))
            }
        }
        return readings
    }
}
#endif
