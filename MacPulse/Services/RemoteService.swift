import Foundation
import Network

func R(_ key: String) -> String {
    NSLocalizedString(key, tableName: "Remote", bundle: .main, value: key, comment: "")
}

extension RemoteSnapshot {
    init(snapshot s: SystemSnapshot, history: [HistoryPoint], deviceName: String) {
        self.init(
            timestamp: s.timestamp.timeIntervalSince1970,
            deviceName: deviceName,
            model: s.system.model,
            macOSVersion: s.system.macOSVersion,
            uptime: s.system.uptime,
            cpu: CPUInfo(
                usage: s.cpu.totalUsage,
                user: s.cpu.user,
                system: s.cpu.system,
                perCore: s.cpu.perCore,
                coreCount: s.cpu.coreCount,
                brand: s.cpu.brand
            ),
            memory: MemoryInfo(
                total: s.memory.total,
                used: s.memory.used,
                available: s.memory.available,
                compressed: s.memory.compressed,
                swapUsed: s.memory.swapUsed,
                pressure: s.memory.pressure
            ),
            gpu: GPUInfo(
                usage: s.gpu.usage,
                memoryUsed: s.gpu.memoryUsed,
                model: s.gpu.model
            ),
            disk: DiskInfo(
                name: s.disk.volumeName,
                total: s.disk.total,
                free: s.disk.free,
                readBytesPerSecond: s.disk.readBytesPerSecond,
                writeBytesPerSecond: s.disk.writeBytesPerSecond
            ),
            network: NetworkInfo(
                downloadBytesPerSecond: s.network.downloadBytesPerSecond,
                uploadBytesPerSecond: s.network.uploadBytesPerSecond,
                isConnected: s.network.isConnected
            ),
            battery: BatteryInfo(
                isPresent: s.battery.isPresent,
                level: s.battery.level,
                isCharging: s.battery.isCharging,
                healthPercent: s.battery.healthPercent,
                cycleCount: s.battery.cycleCount,
                powerWatts: s.battery.powerWatts,
                timeRemainingMinutes: s.battery.timeRemainingMinutes
            ),
            thermal: ThermalInfo(
                cpuTemperature: s.thermal.cpuTemperature,
                gpuTemperature: s.thermal.gpuTemperature,
                fanRPM: s.thermal.fanRPM,
                state: s.thermal.thermalState,
                isThrottling: s.thermal.isThrottling
            ),
            cpuHistory: history.map(\.cpu),
            memoryHistory: history.map(\.memory),
            downloadHistory: history.map(\.download)
        )
    }
}

@MainActor
final class RemoteService {
    static let shared = RemoteService()

    private let broadcaster = RemoteBroadcaster()
    private var runningPIN: String?

    func publish(_ snapshot: SystemSnapshot, history: [HistoryPoint]) {
        let defaults = UserDefaults.standard
        guard defaults.bool(forKey: SettingsStore.Keys.remoteEnabled) else {
            if runningPIN != nil {
                broadcaster.stop()
                runningPIN = nil
            }
            return
        }

        let pin = defaults.string(forKey: SettingsStore.Keys.remotePIN) ?? ""
        guard pin.count == 6 else { return }

        let name = Host.current().localizedName ?? "Mac"
        if runningPIN != pin {
            broadcaster.start(pin: pin, name: name)
            runningPIN = pin
        }
        broadcaster.broadcast(RemoteSnapshot(snapshot: snapshot, history: history, deviceName: name))
    }
}

final class RemoteBroadcaster: @unchecked Sendable {
    static let serviceType = "_macpulse._tcp"

    private let queue = DispatchQueue(label: "pl.macpulse.remote")
    private var listener: NWListener?
    private var pending: [ObjectIdentifier: NWConnection] = [:]
    private var clients: [ObjectIdentifier: NWConnection] = [:]
    private var pin = ""
    private var lastPayload: Data?

    func start(pin: String, name: String) {
        queue.async { [weak self] in
            guard let self else { return }
            self.teardown()
            self.pin = pin
            do {
                let listener = try NWListener(using: .tcp)
                listener.service = NWListener.Service(name: name, type: RemoteBroadcaster.serviceType)
                listener.newConnectionHandler = { connection in
                    self.accept(connection)
                }
                listener.start(queue: self.queue)
                self.listener = listener
            } catch {
                self.listener = nil
            }
        }
    }

    func stop() {
        queue.async { [weak self] in
            guard let self else { return }
            self.teardown()
            self.lastPayload = nil
        }
    }

    func broadcast(_ snapshot: RemoteSnapshot) {
        guard var payload = try? JSONEncoder().encode(snapshot) else { return }
        payload.append(0x0A)
        let data = payload
        queue.async { [weak self] in
            guard let self else { return }
            self.lastPayload = data
            for connection in self.clients.values {
                self.send(data, to: connection)
            }
        }
    }

    private func teardown() {
        listener?.cancel()
        listener = nil
        for connection in pending.values { connection.cancel() }
        for connection in clients.values { connection.cancel() }
        pending.removeAll()
        clients.removeAll()
    }

    private func accept(_ connection: NWConnection) {
        pending[ObjectIdentifier(connection)] = connection
        connection.stateUpdateHandler = { [weak self, weak connection] state in
            guard let self, let connection else { return }
            switch state {
            case .failed, .cancelled:
                self.remove(connection)
            default:
                break
            }
        }
        connection.start(queue: queue)
        connection.receive(minimumIncompleteLength: 1, maximumLength: 128) { [weak self] data, _, _, _ in
            guard let self else { return }
            let hello = data
                .flatMap { String(data: $0, encoding: .utf8) }?
                .trimmingCharacters(in: .whitespacesAndNewlines)
            if hello == "MACPULSE \(self.pin)" {
                self.promote(connection)
            } else {
                connection.cancel()
                self.remove(connection)
            }
        }
    }

    private func promote(_ connection: NWConnection) {
        let id = ObjectIdentifier(connection)
        pending[id] = nil
        clients[id] = connection
        if let payload = lastPayload {
            send(payload, to: connection)
        }
        watch(connection)
    }

    private func watch(_ connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 1024) { [weak self] _, _, isComplete, error in
            guard let self else { return }
            if isComplete || error != nil {
                connection.cancel()
                self.remove(connection)
            } else {
                self.watch(connection)
            }
        }
    }

    private func remove(_ connection: NWConnection) {
        let id = ObjectIdentifier(connection)
        pending[id] = nil
        clients[id] = nil
    }

    private func send(_ data: Data, to connection: NWConnection) {
        connection.send(content: data, completion: .contentProcessed { [weak self, weak connection] error in
            if error != nil, let self, let connection {
                self.remove(connection)
                connection.cancel()
            }
        })
    }
}
