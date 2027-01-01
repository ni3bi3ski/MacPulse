import Foundation

struct AlertEntry: Codable, Identifiable, Sendable {
    var id = UUID()
    var date: Date
    var kind: String
    var message: String
    var value: Double
}

enum AlertLog {
    private static let limit = 100

    private static var fileURL: URL? {
        let manager = FileManager.default
        guard let base = manager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else { return nil }
        let folder = base.appendingPathComponent("MacPulse", isDirectory: true)
        try? manager.createDirectory(at: folder, withIntermediateDirectories: true)
        return folder.appendingPathComponent("alerts.json")
    }

    static func load() -> [AlertEntry] {
        guard let url = fileURL,
              let data = try? Data(contentsOf: url) else { return [] }
        return (try? JSONDecoder().decode([AlertEntry].self, from: data)) ?? []
    }

    static func save(_ entries: [AlertEntry]) {
        guard let url = fileURL else { return }
        let trimmed = Array(entries.suffix(limit))
        guard let data = try? JSONEncoder().encode(trimmed) else { return }
        try? data.write(to: url, options: .atomic)
    }

    static func clear() {
        guard let url = fileURL else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
