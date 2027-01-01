import Foundation

struct BluetoothDevice: Sendable, Identifiable {
    var id: String { name }
    var name: String
    var battery: Double
}

struct BluetoothStats: Sendable {
    var devices: [BluetoothDevice] = []

    static let empty = BluetoothStats()
}
