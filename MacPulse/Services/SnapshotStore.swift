import Foundation
import Observation

@MainActor
@Observable
final class SnapshotStore {
    private(set) var snapshot: SystemSnapshot?
    private(set) var history: [HistoryPoint] = []
    private(set) var archive: [HistoryPoint] = []
    private(set) var isRunning = false
    private(set) var lastError: String?

    private let sampler = SystemSampler()
    private var task: Task<Void, Never>?
    private var tick = 0
    private var saveTick = 0

    private static let chartLimit = 60
    private static let archiveLimit = 25_200

    init() {
        archive = HistoryStore.load()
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

    private func persistArchive() {
        let points = archive
        Task.detached(priority: .utility) {
            HistoryStore.save(points)
        }
    }

    func archive(since date: Date) -> [HistoryPoint] {
        archive.filter { $0.date >= date }
    }
}
