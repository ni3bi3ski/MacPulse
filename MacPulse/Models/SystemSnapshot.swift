import Foundation

struct SystemSnapshot: Sendable {
    var timestamp: Date = .now
    var cpu: CPUStats = .empty
    var gpu: GPUStats = .empty
    var memory: MemoryStats = .empty
    var disk: DiskStats = .empty
    var network: NetworkStats = .empty
    var battery: BatteryStats = .empty
    var bluetooth: BluetoothStats = .empty
    var thermal: ThermalStats = .empty
    var system: SystemStats = .empty
    var processes: [ProcessStats] = []

    static let empty = SystemSnapshot()
}

struct CPUStats: Sendable {
    var totalUsage: Double = 0
    var perCore: [Double] = []
    var user: Double = 0
    var system: Double = 0
    var idle: Double = 1
    var frequencyMHz: Double?
    var coreCount: Int = 0
    var performanceCores: Int?
    var efficiencyCores: Int?
    var loadAverage: [Double] = [0, 0, 0]
    var brand: String = ""

    static let empty = CPUStats()
}

struct GPUStats: Sendable {
    var usage: Double?
    var memoryUsed: UInt64?
    var memoryTotal: UInt64?
    var model: String?
    var coreCount: Int?
    var temperature: Double?

    static let empty = GPUStats()
}

struct MemoryStats: Sendable {
    var total: UInt64 = 0
    var used: UInt64 = 0
    var available: UInt64 = 0
    var wired: UInt64 = 0
    var compressed: UInt64 = 0
    var swapUsed: UInt64 = 0
    var swapTotal: UInt64 = 0
    var pressure: String = "normal"

    var usageFraction: Double {
        guard total > 0 else { return 0 }
        return min(1, Double(used) / Double(total))
    }

    static let empty = MemoryStats()
}

struct DiskStats: Sendable {
    var volumeName: String = "Macintosh HD"
    var total: UInt64 = 0
    var free: UInt64 = 0
    var readBytesPerSecond: Double?
    var writeBytesPerSecond: Double?
    var readIOPS: Double?
    var writeIOPS: Double?
    var smartStatus: String?

    var used: UInt64 { total > free ? total - free : 0 }
    var usageFraction: Double {
        guard total > 0 else { return 0 }
        return min(1, Double(used) / Double(total))
    }

    static let empty = DiskStats()
}

struct NetworkStats: Sendable {
    var downloadBytesPerSecond: Double = 0
    var uploadBytesPerSecond: Double = 0
    var receivedPackets: UInt64 = 0
    var sentPackets: UInt64 = 0
    var interfaces: [String] = []
    var isConnected: Bool = false
    var publicIP: String?

    static let empty = NetworkStats()
}

struct BatteryStats: Sendable {
    var isPresent: Bool = false
    var level: Double = 0
    var isCharging: Bool = false
    var healthPercent: Double?
    var cycleCount: Int?
    var temperature: Double?
    var voltage: Double?
    var amperage: Double?
    var powerWatts: Double?
    var timeRemainingMinutes: Int?

    static let empty = BatteryStats()
}

struct ThermalStats: Sendable {
    var cpuTemperature: Double?
    var gpuTemperature: Double?
    var fanRPM: [Double] = []
    var thermalState: String = "nominal"
    var isThrottling: Bool = false

    static let empty = ThermalStats()
}

struct SystemStats: Sendable {
    var uptime: TimeInterval = 0
    var macOSVersion: String = ""
    var model: String = ""
    var loadAverage: [Double] = [0, 0, 0]
    var processCount: Int = 0

    static let empty = SystemStats()
}

struct ProcessStats: Sendable, Identifiable {
    var id: Int32 { pid }
    var pid: Int32
    var name: String
    var cpuPercent: Double
    var memoryBytes: UInt64
}
