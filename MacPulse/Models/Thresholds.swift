import SwiftUI

enum MetricLevel: Sendable {
    case normal, elevated, high, critical

    var color: Color {
        switch self {
        case .normal: return .green
        case .elevated: return .yellow
        case .high: return .orange
        case .critical: return .red
        }
    }
}

enum Thresholds {
    static func level(for fraction: Double) -> MetricLevel {
        switch fraction {
        case ..<0.60: return .normal
        case ..<0.75: return .elevated
        case ..<0.90: return .high
        default: return .critical
        }
    }

    static func temperatureLevel(_ celsius: Double) -> MetricLevel {
        switch celsius {
        case ..<70: return .normal
        case ..<80: return .elevated
        case ..<90: return .high
        default: return .critical
        }
    }

    static func batteryLevel(_ fraction: Double) -> MetricLevel {
        switch fraction {
        case 0.40...: return .normal
        case 0.20...: return .elevated
        case 0.10...: return .high
        default: return .critical
        }
    }
}
