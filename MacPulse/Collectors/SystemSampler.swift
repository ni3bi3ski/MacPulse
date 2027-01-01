import Foundation

actor SystemSampler {
    private let cpuCollector = CPUCollector()
    private let memoryCollector = MemoryCollector()
    private let networkCollector = NetworkCollector()
    private let diskCollector = DiskCollector()
    private let batteryCollector = BatteryCollector()
    private let bluetoothCollector = BluetoothCollector()
    private let thermalCollector = ThermalCollector()
    private let gpuCollector = GPUCollector()
    private let processCollector = ProcessCollector()
    private let systemCollector = SystemInfoCollector()

    private var lastGPU = GPUStats.empty
    private var lastDisk = DiskStats.empty
    private var lastBattery = BatteryStats.empty
    private var lastBluetooth = BluetoothStats.empty
    private var lastThermal = ThermalStats.empty
    private var lastProcessCount = 0

    func sample(includeSlow: Bool) -> SystemSnapshot {
        var snapshot = SystemSnapshot()
        snapshot.cpu = cpuCollector.sample()
        snapshot.memory = memoryCollector.sample()
        snapshot.network = networkCollector.sample()
        snapshot.system = systemCollector.sample()
        snapshot.system.loadAverage = snapshot.cpu.loadAverage

        let processResult = processCollector.sample()
        snapshot.processes = processResult.processes
        lastProcessCount = processResult.count
        snapshot.system.processCount = lastProcessCount

        if includeSlow {
            lastGPU = gpuCollector.sample()
            lastDisk = diskCollector.sample()
            lastBattery = batteryCollector.sample()
            lastBluetooth = bluetoothCollector.sample()
            lastThermal = thermalCollector.sample()
        }

        snapshot.gpu = lastGPU
        snapshot.disk = lastDisk
        snapshot.battery = lastBattery
        snapshot.bluetooth = lastBluetooth
        snapshot.thermal = lastThermal

        snapshot.gpu.temperature = lastThermal.gpuTemperature
        snapshot.system.processCount = lastProcessCount
        snapshot.system.loadAverage = snapshot.cpu.loadAverage
        return snapshot
    }
}
