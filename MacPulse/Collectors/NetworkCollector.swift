import Foundation
import Darwin
import Network

final class NetworkPathMonitor: @unchecked Sendable {
    private let monitor = NWPathMonitor()
    private let queue = DispatchQueue(label: "pl.macpulse.network.path")
    private let lock = NSLock()
    private var connected = false

    init() {
        monitor.pathUpdateHandler = { [weak self] path in
            guard let self else { return }
            self.lock.lock()
            self.connected = path.status == .satisfied
            self.lock.unlock()
        }
        monitor.start(queue: queue)
    }

    deinit { monitor.cancel() }

    var isConnected: Bool {
        lock.lock()
        defer { lock.unlock() }
        return connected
    }
}

final class NetworkCollector {
    private let pathMonitor = NetworkPathMonitor()
    private var previousReceived: UInt64 = 0
    private var previousSent: UInt64 = 0
    private var previousPacketsIn: UInt64 = 0
    private var previousPacketsOut: UInt64 = 0
    private var previousDate: Date?

    func sample() -> NetworkStats {
        var stats = NetworkStats()
        stats.isConnected = pathMonitor.isConnected
        var received: UInt64 = 0
        var sent: UInt64 = 0
        var packetsIn: UInt64 = 0
        var packetsOut: UInt64 = 0
        var interfaces: [String] = []

        var pointer: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&pointer) == 0 else { return stats }
        defer { freeifaddrs(pointer) }

        var cursor = pointer
        while let current = cursor {
            let interface = current.pointee
            if let address = interface.ifa_addr, address.pointee.sa_family == UInt8(AF_LINK) {
                let name = interface.ifa_name.flatMap { String(validatingUTF8: $0) } ?? "unknown"
                if !name.hasPrefix("lo"), let data = interface.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                    received &+= UInt64(networkData.ifi_ibytes)
                    sent &+= UInt64(networkData.ifi_obytes)
                    packetsIn &+= UInt64(networkData.ifi_ipackets)
                    packetsOut &+= UInt64(networkData.ifi_opackets)
                    if !interfaces.contains(name) { interfaces.append(name) }
                }
            }
            cursor = interface.ifa_next
        }

        let now = Date()
        let elapsed = previousDate.map { max(0.2, now.timeIntervalSince($0)) } ?? 1
        if received >= previousReceived {
            stats.downloadBytesPerSecond = Double(received - previousReceived) / elapsed
        }
        if sent >= previousSent {
            stats.uploadBytesPerSecond = Double(sent - previousSent) / elapsed
        }
        stats.receivedPackets = previousPacketsIn > 0 ? packetsIn &- previousPacketsIn : packetsIn
        stats.sentPackets = previousPacketsOut > 0 ? packetsOut &- previousPacketsOut : packetsOut
        stats.interfaces = interfaces.sorted()

        previousReceived = received
        previousSent = sent
        previousPacketsIn = packetsIn
        previousPacketsOut = packetsOut
        previousDate = now
        return stats
    }
}
