import Foundation
import Observation

@MainActor
@Observable
final class SettingsStore {
    var refreshInterval: Double {
        didSet { defaults.set(refreshInterval, forKey: Keys.refreshInterval) }
    }
    var ramThreshold: Double {
        didSet { defaults.set(ramThreshold, forKey: Keys.ramThreshold) }
    }
    var cpuThreshold: Double {
        didSet { defaults.set(cpuThreshold, forKey: Keys.cpuThreshold) }
    }
    var temperatureThreshold: Double {
        didSet { defaults.set(temperatureThreshold, forKey: Keys.temperatureThreshold) }
    }
    var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Keys.notificationsEnabled) }
    }
    var menuBarMetrics: Bool {
        didSet { defaults.set(menuBarMetrics, forKey: Keys.menuBarMetrics) }
    }

    private let defaults = UserDefaults.standard

    enum Keys {
        static let refreshInterval = "refreshInterval"
        static let ramThreshold = "ramThreshold"
        static let cpuThreshold = "cpuThreshold"
        static let temperatureThreshold = "temperatureThreshold"
        static let notificationsEnabled = "notificationsEnabled"
        static let menuBarMetrics = "menuBarMetrics"
    }

    init() {
        refreshInterval = defaults.object(forKey: Keys.refreshInterval) as? Double ?? 1
        ramThreshold = defaults.object(forKey: Keys.ramThreshold) as? Double ?? 90
        cpuThreshold = defaults.object(forKey: Keys.cpuThreshold) as? Double ?? 90
        temperatureThreshold = defaults.object(forKey: Keys.temperatureThreshold) as? Double ?? 90
        notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
        menuBarMetrics = defaults.object(forKey: Keys.menuBarMetrics) as? Bool ?? true
    }
}
