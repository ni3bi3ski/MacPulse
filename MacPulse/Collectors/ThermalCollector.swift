import Foundation
import CoreFoundation
import Darwin

final class ThermalCollector {
    private let smc = SMCReader()
    private let hid = HIDTemperatureReader()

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
        let hidReadings = hid?.readAll() ?? []

        stats.cpuTemperature = averageTemperature(keys: cpuKeys) ?? cpuFromHID(hidReadings)
        stats.gpuTemperature = averageTemperature(keys: gpuKeys) ?? gpuFromHID(hidReadings)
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

    private func cpuFromHID(_ readings: [HIDTemperatureReader.Reading]) -> Double? {
        let cpu = readings.filter {
            let name = $0.name.lowercased()
            return name.contains("tdie") || name.contains("tdev") || name.contains("cpu")
        }
        let values = (cpu.isEmpty ? readings : cpu).map(\.celsius).filter { $0 > 0 && $0 < 130 }
        return values.max()
    }

    private func gpuFromHID(_ readings: [HIDTemperatureReader.Reading]) -> Double? {
        let gpu = readings.filter {
            let name = $0.name.lowercased()
            return name.contains("gpu") || name.contains("tgpu")
        }
        guard let value = gpu.map(\.celsius).filter({ $0 > 0 && $0 < 130 }).max() else { return nil }
        return value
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

private typealias HIDClientCreate = @convention(c) (CFAllocator?) -> CFTypeRef?
private typealias HIDClientSetMatching = @convention(c) (CFTypeRef?, CFDictionary?) -> Void
private typealias HIDClientCopyServices = @convention(c) (CFTypeRef?) -> CFArray?
private typealias HIDServiceCopyEvent = @convention(c) (CFTypeRef?, Int64, Int64, Int64) -> CFTypeRef?
private typealias HIDServiceCopyProperty = @convention(c) (CFTypeRef?, CFString) -> CFTypeRef?
private typealias HIDEventGetFloat = @convention(c) (CFTypeRef?, Int32) -> Double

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

    init?() {
        guard let handle = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW) else { return nil }
        guard let create = dlsym(handle, "IOHIDEventSystemClientCreate"),
              let matching = dlsym(handle, "IOHIDEventSystemClientSetMatching"),
              let services = dlsym(handle, "IOHIDEventSystemClientCopyServices"),
              let event = dlsym(handle, "IOHIDServiceClientCopyEvent"),
              let property = dlsym(handle, "IOHIDServiceClientCopyProperty"),
              let float = dlsym(handle, "IOHIDEventGetFloatValue") else {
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
    }

    deinit { dlclose(handle) }

    func readAll() -> [Reading] {
        guard let client = createClient(kCFAllocatorDefault) else { return [] }
        defer { CFRelease(client) }

        let matching: [String: Any] = [
            "PrimaryUsagePage": 0xff00,
            "PrimaryUsage": 5
        ]
        setMatching(client, matching as CFDictionary)
        guard let services = copyServices(client) else { return [] }
        defer { CFRelease(services) }

        var readings: [Reading] = []
        let count = CFArrayGetCount(services)
        for index in 0..<count {
            guard let rawService = CFArrayGetValueAtIndex(services, index) else { continue }
            let service = unsafeBitCast(rawService, to: CFTypeRef.self)

            var name = "PMU sensor \(index)"
            if let property = copyProperty(service, "Product" as CFString) {
                if let string = property as? String { name = string }
                CFRelease(property)
            }

            guard let event = copyEvent(service, 15, 0, 0) else { continue }
            let celsius = getFloat(event, 15 << 16)
            CFRelease(event)

            if celsius > 0, celsius < 130 {
                readings.append(Reading(name: name, celsius: celsius))
            }
        }
        return readings
    }
}
