import Foundation
import UserNotifications
import Observation

@MainActor
final class NotificationService {
    static let shared = NotificationService()
    private var lastSent: [String: Date] = [:]
    private var authorized = false

    func requestAuthorization() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound]) { [weak self] granted, _ in
            Task { @MainActor in self?.authorized = granted }
        }
    }

    func evaluate(_ snapshot: SystemSnapshot) {
        guard (UserDefaults.standard.object(forKey: SettingsStore.Keys.notificationsEnabled) as? Bool ?? true) else { return }
        guard authorized else { return }

        let ramThreshold = UserDefaults.standard.object(forKey: SettingsStore.Keys.ramThreshold) as? Double ?? 90
        let cpuThreshold = UserDefaults.standard.object(forKey: SettingsStore.Keys.cpuThreshold) as? Double ?? 90
        let tempThreshold = UserDefaults.standard.object(forKey: SettingsStore.Keys.temperatureThreshold) as? Double ?? 90

        if snapshot.memory.usageFraction * 100 >= ramThreshold {
            send(id: "ram", title: L("notification.ram.title"), body: String(format: L("notification.ram.body"), snapshot.memory.usageFraction * 100))
        }
        if snapshot.cpu.totalUsage * 100 >= cpuThreshold {
            send(id: "cpu", title: L("notification.cpu.title"), body: String(format: L("notification.cpu.body"), snapshot.cpu.totalUsage * 100))
        }
        if let temperature = snapshot.thermal.cpuTemperature, temperature >= tempThreshold {
            send(id: "temperature", title: L("notification.temp.title"), body: String(format: L("notification.temp.body"), temperature))
        }
    }

    private func send(id: String, title: String, body: String) {
        let now = Date()
        if let last = lastSent[id], now.timeIntervalSince(last) < 300 { return }
        lastSent[id] = now

        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        let request = UNNotificationRequest(identifier: "macpulse.\(id).\(Int(now.timeIntervalSince1970))", content: content, trigger: nil)
        UNUserNotificationCenter.current().add(request)
    }
}
