import Foundation

struct HistoryPoint: Sendable, Identifiable, Codable {
    var id: Date { date }
    var date: Date
    var cpu: Double
    var memory: Double
    var download: Double
    var upload: Double
    var cpuTemperature: Double?
    var gpuTemperature: Double?
}
