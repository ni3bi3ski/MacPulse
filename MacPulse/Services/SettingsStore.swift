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
    var cardOrder: [String] {
        didSet { defaults.set(cardOrder, forKey: Keys.cardOrder) }
    }
    var hiddenCards: [String] {
        didSet { defaults.set(hiddenCards, forKey: Keys.hiddenCards) }
    }
    var cardSizes: [String: String] {
        didSet { defaults.set(cardSizes, forKey: Keys.cardSizes) }
    }
    var cardSpans: [String: Double] {
        didSet { defaults.set(cardSpans, forKey: Keys.cardSpans) }
    }
    var cardHeights: [String: Double] {
        didSet { defaults.set(cardHeights, forKey: Keys.cardHeights) }
    }
    var remoteEnabled: Bool {
        didSet { defaults.set(remoteEnabled, forKey: Keys.remoteEnabled) }
    }
    var remotePIN: String {
        didSet { defaults.set(remotePIN, forKey: Keys.remotePIN) }
    }

    private let defaults = UserDefaults.standard

    enum Keys {
        static let refreshInterval = "refreshInterval"
        static let ramThreshold = "ramThreshold"
        static let cpuThreshold = "cpuThreshold"
        static let temperatureThreshold = "temperatureThreshold"
        static let notificationsEnabled = "notificationsEnabled"
        static let menuBarMetrics = "menuBarMetrics"
        static let cardOrder = "cardOrder"
        static let hiddenCards = "hiddenCards"
        static let cardSizes = "cardSizes"
        static let cardHeights = "cardHeights"
        static let cardSpans = "cardSpans"
        static let remoteEnabled = "remoteEnabled"
        static let remotePIN = "remotePIN"
    }

    init() {
        refreshInterval = defaults.object(forKey: Keys.refreshInterval) as? Double ?? 1
        ramThreshold = defaults.object(forKey: Keys.ramThreshold) as? Double ?? 90
        cpuThreshold = defaults.object(forKey: Keys.cpuThreshold) as? Double ?? 90
        temperatureThreshold = defaults.object(forKey: Keys.temperatureThreshold) as? Double ?? 90
        notificationsEnabled = defaults.object(forKey: Keys.notificationsEnabled) as? Bool ?? true
        menuBarMetrics = defaults.object(forKey: Keys.menuBarMetrics) as? Bool ?? true
        let storedOrder = defaults.stringArray(forKey: Keys.cardOrder) ?? []
        let allIDs = DashboardCard.allCases.map(\.rawValue)
        cardOrder = allIDs.filter { storedOrder.contains($0) }
            + allIDs.filter { !storedOrder.contains($0) }
        hiddenCards = defaults.stringArray(forKey: Keys.hiddenCards) ?? []
        cardSizes = defaults.dictionary(forKey: Keys.cardSizes) as? [String: String] ?? [:]
        cardHeights = defaults.dictionary(forKey: Keys.cardHeights) as? [String: Double] ?? [:]
        cardSpans = defaults.dictionary(forKey: Keys.cardSpans) as? [String: Double] ?? [:]
        remoteEnabled = defaults.bool(forKey: Keys.remoteEnabled)
        if let storedPIN = defaults.string(forKey: Keys.remotePIN), storedPIN.count == 6 {
            remotePIN = storedPIN
        } else {
            let newPIN = SettingsStore.makePIN()
            remotePIN = newPIN
            defaults.set(newPIN, forKey: Keys.remotePIN)
        }
    }

    private static func makePIN() -> String {
        String(format: "%06d", Int.random(in: 0...999_999))
    }

    func regeneratePIN() {
        remotePIN = SettingsStore.makePIN()
    }

    var orderedCards: [DashboardCard] {
        cardOrder.compactMap { DashboardCard(rawValue: $0) }
    }

    func isVisible(_ card: DashboardCard) -> Bool {
        !hiddenCards.contains(card.rawValue)
    }

    func setVisible(_ card: DashboardCard, _ visible: Bool) {
        var updated = hiddenCards
        if visible {
            updated.removeAll { $0 == card.rawValue }
        } else if !updated.contains(card.rawValue) {
            updated.append(card.rawValue)
        }
        hiddenCards = updated
    }

    func moveCard(_ card: DashboardCard, offset: Int) {
        guard let index = cardOrder.firstIndex(of: card.rawValue) else { return }
        let target = index + offset
        guard cardOrder.indices.contains(target) else { return }
        cardOrder.swapAt(index, target)
    }

    func moveCard(_ card: DashboardCard, before target: DashboardCard) {
        guard card != target else { return }
        var order = cardOrder
        guard let from = order.firstIndex(of: card.rawValue) else { return }
        order.remove(at: from)
        guard let to = order.firstIndex(of: target.rawValue) else { return }
        order.insert(card.rawValue, at: to)
        cardOrder = order
    }

    func cardSpan(for card: DashboardCard) -> Double {
        if let value = cardSpans[card.rawValue] {
            return min(3, max(0.3, value))
        }
        if let raw = cardSizes[card.rawValue], let size = DashboardCardSize(rawValue: raw) {
            return Double(size.columns)
        }
        return 1
    }

    func setSpan(_ span: Double, for card: DashboardCard) {
        var updated = cardSpans
        updated[card.rawValue] = min(3, max(0.3, span))
        cardSpans = updated
    }

    func cardSize(for card: DashboardCard) -> DashboardCardSize {
        let columns = min(3, max(1, Int(cardSpan(for: card).rounded())))
        return DashboardCardSize.allCases.first { $0.columns == columns } ?? .small
    }

    func setSize(_ size: DashboardCardSize, for card: DashboardCard) {
        var updatedSizes = cardSizes
        updatedSizes[card.rawValue] = size.rawValue
        cardSizes = updatedSizes
        setSpan(Double(size.columns), for: card)
    }

    func cardHeight(for card: DashboardCard) -> CGFloat {
        CGFloat(cardHeights[card.rawValue] ?? 440)
    }

    func setHeight(_ height: CGFloat, for card: DashboardCard) {
        var updated = cardHeights
        updated[card.rawValue] = Double(height)
        cardHeights = updated
    }

    func showAllCards() {
        hiddenCards = []
    }

    func resetCards() {
        cardOrder = DashboardCard.allCases.map(\.rawValue)
        hiddenCards = []
        cardSizes = [:]
        cardSpans = [:]
        cardHeights = [:]
    }
}
