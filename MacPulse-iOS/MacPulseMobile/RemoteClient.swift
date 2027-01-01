import Foundation
import Network
import Observation

struct DiscoveredMac: Identifiable, Hashable {
    let name: String
    let endpoint: NWEndpoint
    var id: String { name }
}

@MainActor
@Observable
final class RemoteClient {
    enum Status: Equatable {
        case idle
        case searching
        case connecting(String)
        case connected(String)
        case failed(String)
    }

    private(set) var status: Status = .idle
    private(set) var snapshot: RemoteSnapshot?
    private(set) var macs: [DiscoveredMac] = []

    var pin: String {
        didSet { UserDefaults.standard.set(pin, forKey: "pin") }
    }

    private var savedMacName: String?
    private var browser: NWBrowser?
    private var connection: NWConnection?
    private var target: DiscoveredMac?
    private var buffer = Data()
    private var gotData = false
    private var reconnectTask: Task<Void, Never>?

    init() {
        pin = UserDefaults.standard.string(forKey: "pin") ?? ""
        savedMacName = UserDefaults.standard.string(forKey: "macName")
    }

    func startBrowsing() {
        guard browser == nil else { return }
        if snapshot == nil { status = .searching }

        let browser = NWBrowser(for: .bonjour(type: "_macpulse._tcp", domain: nil), using: .tcp)
        browser.browseResultsChangedHandler = { [weak self] results, _ in
            let found = results.compactMap { result -> DiscoveredMac? in
                if case let .service(name, _, _, _) = result.endpoint {
                    return DiscoveredMac(name: name, endpoint: result.endpoint)
                }
                return nil
            }
            .sorted { $0.name < $1.name }
            Task { @MainActor in
                self?.update(found)
            }
        }
        browser.start(queue: .main)
        self.browser = browser
    }

    func connect(to mac: DiscoveredMac) {
        guard pin.count == 6 else {
            status = .failed("Wpisz 6-cyfrowy PIN z ustawień MacPulse na Macu.")
            return
        }
        teardownConnection()
        target = mac
        savedMacName = mac.name
        UserDefaults.standard.set(mac.name, forKey: "macName")
        status = .connecting(mac.name)

        let connection = NWConnection(to: mac.endpoint, using: .tcp)
        self.connection = connection
        connection.stateUpdateHandler = { [weak self] state in
            Task { @MainActor in
                self?.handle(state, for: connection, mac: mac)
            }
        }
        connection.start(queue: .main)
    }

    func disconnect() {
        reconnectTask?.cancel()
        teardownConnection()
        target = nil
        snapshot = nil
        status = .idle
    }

    private func update(_ found: [DiscoveredMac]) {
        macs = found
        guard connection == nil, pin.count == 6 else { return }
        if let preferred = found.first(where: { $0.name == savedMacName }) {
            connect(to: preferred)
        } else if found.count == 1, let only = found.first {
            connect(to: only)
        }
    }

    private func handle(_ state: NWConnection.State, for connection: NWConnection, mac: DiscoveredMac) {
        guard connection === self.connection else { return }
        switch state {
        case .ready:
            let hello = Data("MACPULSE \(pin)\n".utf8)
            connection.send(content: hello, completion: .contentProcessed { _ in })
            status = .connected(mac.name)
            buffer.removeAll()
            gotData = false
            receive(on: connection)
        case .failed(let error):
            teardownConnection()
            status = .failed("Połączenie nie powiodło się: \(error.localizedDescription)")
            scheduleReconnect()
        case .waiting(let error):
            status = .failed("Nie można połączyć się z Makiem. Sprawdź zgodę na dostęp do sieci lokalnej i Wi-Fi. (\(error.localizedDescription))")
        default:
            break
        }
    }

    private func receive(on connection: NWConnection) {
        connection.receive(minimumIncompleteLength: 1, maximumLength: 65_536) { [weak self] data, _, isComplete, error in
            Task { @MainActor in
                guard let self, connection === self.connection else { return }
                if let data, !data.isEmpty {
                    self.buffer.append(data)
                    self.drain()
                }
                if isComplete || error != nil {
                    self.connectionEnded()
                } else {
                    self.receive(on: connection)
                }
            }
        }
    }

    private func drain() {
        while let newline = buffer.firstIndex(of: 0x0A) {
            let line = buffer.subdata(in: buffer.startIndex..<newline)
            buffer.removeSubrange(buffer.startIndex...newline)
            if let decoded = try? JSONDecoder().decode(RemoteSnapshot.self, from: line) {
                snapshot = decoded
                gotData = true
            }
        }
    }

    private func connectionEnded() {
        let hadData = gotData
        teardownConnection()
        if hadData {
            status = .failed("Utracono połączenie z Makiem. Łączę ponownie…")
            scheduleReconnect()
        } else {
            snapshot = nil
            status = .failed("Mac odrzucił połączenie. Sprawdź PIN i czy udostępnianie jest włączone.")
        }
    }

    private func scheduleReconnect() {
        reconnectTask?.cancel()
        reconnectTask = Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled, let self, let target = self.target else { return }
            let current = self.macs.first(where: { $0.name == target.name }) ?? target
            self.connect(to: current)
        }
    }

    private func teardownConnection() {
        connection?.cancel()
        connection = nil
        buffer.removeAll()
        gotData = false
    }
}
