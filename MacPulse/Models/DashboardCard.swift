import Foundation

enum DashboardCard: String, CaseIterable, Identifiable, Sendable {
    case cpu, memory, gpu, network, disk, battery, thermal, system, processes

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cpu: return L("cpu.title")
        case .memory: return L("ram.title")
        case .gpu: return L("gpu.title")
        case .network: return L("network.title")
        case .disk: return L("disk.title")
        case .battery: return L("battery.title")
        case .thermal: return L("thermal.title")
        case .system: return L("system.title")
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
        case .thermal: return "thermometer.medium"
        case .system: return "desktopcomputer"
        case .processes: return "list.bullet.rectangle"
        }
    }
}
