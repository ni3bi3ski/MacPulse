import Foundation
import Observation

@MainActor
@Observable
final class SnapshotStore {
    private(set) var snapshot: SystemSnapshot?
    private(set) var history: [HistoryPoint] = []
    private(set) var archive: [HistoryPoint] = []
    private(set) var alerts: [AlertEntry] = []
    private(set) var isRunning = false
    private(set) var lastError: String?

    private let sampler = SystemSampler()
    private var task: Task<Void, Never>?
    private var tick = 0
    private var saveTick = 0
    private var cpuBreach = false
    private var ramBreach = false
    private var tempBreach = false

    private static let chartLimit = 60
    private static let archiveLimit = 25_200

    init() {
        archive = HistoryStore.load()
        alerts = AlertLog.load()
        start()
    }

    func start() {
        guard task == nil else { return }
        isRunning = true
        NotificationService.shared.requestAuthorization()
        task = Task { [weak self] in
            guard let self else { return }
            while !Task.isCancelled {
                let slow = self.tick % 3 == 0
                let current = await self.sampler.sample(includeSlow: slow)
                if Task.isCancelled { break }
                self.snapshot = current
                self.lastError = nil
                self.appendHistory(current)
                self.evaluateAlerts(current)
                NotificationService.shared.evaluate(current)
                RemoteService.shared.publish(current, history: self.history)
                self.tick += 1
                let interval = max(1, UserDefaults.standard.object(forKey: SettingsStore.Keys.refreshInterval) as? Double ?? 1)
                try? await Task.sleep(for: .seconds(interval))
            }
            self.isRunning = false
        }
    }

    func stop() {
        task?.cancel()
        task = nil
        isRunning = false
        persistArchive()
    }

    func clearArchive() {
        archive.removeAll()
        HistoryStore.clear()
    }

    func clearAlerts() {
        alerts.removeAll()
        AlertLog.clear()
    }

    func archive(since date: Date) -> [HistoryPoint] {
        archive.filter { $0.date >= date }
    }

    private func appendHistory(_ snapshot: SystemSnapshot) {
        let point = HistoryPoint(
            date: snapshot.timestamp,
            cpu: snapshot.cpu.totalUsage,
            memory: snapshot.memory.usageFraction,
            download: snapshot.network.downloadBytesPerSecond,
            upload: snapshot.network.uploadBytesPerSecond,
            cpuTemperature: snapshot.thermal.cpuTemperature,
            gpuTemperature: snapshot.thermal.gpuTemperature
        )
        history.append(point)
        if history.count > Self.chartLimit { history.removeFirst(history.count - Self.chartLimit) }

        archive.append(point)
        if archive.count > Self.archiveLimit { archive.removeFirst(archive.count - Self.archiveLimit) }

        saveTick += 1
        if saveTick >= 30 {
            saveTick = 0
            persistArchive()
        }
    }

    private func evaluateAlerts(_ snapshot: SystemSnapshot) {
        let defaults = UserDefaults.standard
        let cpuThreshold = defaults.object(forKey: SettingsStore.Keys.cpuThreshold) as? Double ?? 90
        let ramThreshold = defaults.object(forKey: SettingsStore.Keys.ramThreshold) as? Double ?? 90
        let tempThreshold = defaults.object(forKey: SettingsStore.Keys.temperatureThreshold) as? Double ?? 90

        let cpu = snapshot.cpu.totalUsage * 100
        let ram = snapshot.memory.usageFraction * 100
        let temp = snapshot.thermal.cpuTemperature ?? 0

        record(&cpuBreach, value: cpu, threshold: cpuThreshold, kind: "CPU", message: "Użycie CPU przekroczyło \(Int(cpuThreshold))%")
        record(&ramBreach, value: ram, threshold: ramThreshold, kind: "RAM", message: "Użycie pamięci przekroczyło \(Int(ramThreshold))%")
        if snapshot.thermal.cpuTemperature != nil {
            record(&tempBreach, value: temp, threshold: tempThreshold, kind: "Temperatura", message: "Temperatura CPU przekroczyła \(Int(tempThreshold))°C")
        }
    }

    private func record(_ flag: inout Bool, value: Double, threshold: Double, kind: String, message: String) {
        let above = value >= threshold
        defer { flag = above }
        guard above, !flag else { return }
        alerts.append(AlertEntry(date: .now, kind: kind, message: message, value: value))
        if alerts.count > 100 { alerts.removeFirst(alerts.count - 100) }
        let snapshotAlerts = alerts
        Task.detached(priority: .utility) {
            AlertLog.save(snapshotAlerts)
        }
    }

    private func persistArchive() {
        let points = archive
        Task.detached(priority: .utility) {
            HistoryStore.save(points)
        }
    }
}
