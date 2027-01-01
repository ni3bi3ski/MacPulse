import Foundation

struct RemoteSnapshot: Codable, Sendable {
    var version = 1
    var timestamp: Double
    var deviceName: String
    var model: String
    var macOSVersion: String
    var uptime: Double

    var cpu: CPUInfo
    var memory: MemoryInfo
    var gpu: GPUInfo
    var disk: DiskInfo
    var network: NetworkInfo
    var battery: BatteryInfo
    var thermal: ThermalInfo

    var cpuHistory: [Double]
    var memoryHistory: [Double]
    var downloadHistory: [Double]

    struct CPUInfo: Codable, Sendable {
        var usage: Double
        var user: Double
        var system: Double
        var perCore: [Double]
        var coreCount: Int
        var brand: String
    }

    struct MemoryInfo: Codable, Sendable {
        var total: UInt64
        var used: UInt64
        var available: UInt64
        var compressed: UInt64
        var swapUsed: UInt64
        var pressure: String
    }

    struct GPUInfo: Codable, Sendable {
        var usage: Double?
        var memoryUsed: UInt64?
        var model: String?
    }

    struct DiskInfo: Codable, Sendable {
        var name: String
        var total: UInt64
        var free: UInt64
        var readBytesPerSecond: Double?
        var writeBytesPerSecond: Double?
    }

    struct NetworkInfo: Codable, Sendable {
        var downloadBytesPerSecond: Double
        var uploadBytesPerSecond: Double
        var isConnected: Bool
    }

    struct BatteryInfo: Codable, Sendable {
        var isPresent: Bool
        var level: Double
        var isCharging: Bool
        var healthPercent: Double?
        var cycleCount: Int?
        var powerWatts: Double?
        var timeRemainingMinutes: Int?
    }

    struct ThermalInfo: Codable, Sendable {
        var cpuTemperature: Double?
        var gpuTemperature: Double?
        var fanRPM: [Double]
        var state: String
        var isThrottling: Bool
    }
}
