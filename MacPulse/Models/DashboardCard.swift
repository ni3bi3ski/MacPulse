import Foundation

enum DashboardCard: String, CaseIterable, Identifiable, Sendable {
    case cpu, memory, gpu, network, disk, battery, bluetooth, thermal, system, alerts, processes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cpu: return L("cpu.title")
        case .memory: return L("ram.title")
        case .gpu: return L("gpu.title")
        case .network: return L("network.title")
        case .disk: return L("disk.title")
        case .battery: return L("battery.title")
        case .bluetooth: return "Bluetooth"
        case .thermal: return L("thermal.title")
        case .system: return L("system.title")
        case .alerts: return "Alerty"
        case .processes: return L("processes.title")
        }
    }

    var icon: String {
        switch self {
        case .cpu: return "cpu"
        case .memory: return "memorychip"
        case .gpu: return "display"
        case .network: return "network"
        case .disk: return "internaldrive"
        case .battery: return "battery.75percent"
        case .bluetooth: return "dot.radiowaves.left.and.right"
        case .thermal: return "thermometer.medium"
        case .system: return "desktopcomputer"
        case .alerts: return "bell.badge"
        case .processes: return "list.bullet.rectangle"
        }
    }
}

enum DashboardCardSize: String, CaseIterable, Identifiable, Sendable {
    case small, medium, large

    var id: String { rawValue }

    var columns: Int {
        switch self {
        case .small: return 1
        case .medium: return 2
        case .large: return 3
        }
    }

    var label: String {
        switch self {
        case .small: return L("size.one")
        case .medium: return L("size.two")
        case .large: return L("size.three")
        }
    }

    var icon: String {
        switch self {
        case .small: return "rectangle"
        case .medium: return "rectangle.split.2x1"
        case .large: return "rectangle.split.3x1"
        }
    }
}
