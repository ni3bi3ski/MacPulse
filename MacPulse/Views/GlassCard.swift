import SwiftUI

private struct CardHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat = 440
}

extension EnvironmentValues {
    var cardHeight: CGFloat {
        get { self[CardHeightKey.self] }
        set { self[CardHeightKey.self] = newValue }
    }
}

struct GlassCard<Content: View>: View {
    var accent: Color = .white
    var height: CGFloat? = nil
    @Environment(\.cardHeight) private var environmentHeight
    @ViewBuilder var content: () -> Content

    var body: some View {
        let resolvedHeight = height ?? environmentHeight
        content()
            .padding(18)
            .frame(maxWidth: .infinity, minHeight: resolvedHeight, maxHeight: resolvedHeight, alignment: .topLeading)
            .clipShape(RoundedRectangle(cornerRadius: 22, style: .continuous))
            .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: 22, style: .continuous)
                    .stroke(
                        LinearGradient(colors: [accent.opacity(0.28), .white.opacity(0.04)], startPoint: .topLeading, endPoint: .bottomTrailing),
                        lineWidth: 1
                    )
            }
            .shadow(color: .black.opacity(0.22), radius: 22, x: 0, y: 12)
    }
}

struct CardHeader: View {
    let title: String
    let icon: String
    var subtitle: String?
    var accent: Color = .cyan

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(accent)
                .frame(width: 28, height: 28)
                .background(accent.opacity(0.14), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
            VStack(alignment: .leading, spacing: 1) {
                Text(title).font(.headline)
                if let subtitle {
                    Text(subtitle).font(.caption).foregroundStyle(.secondary)
                }
            }
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
    }
}

struct MetricValue: View {
    let value: String
    var caption: String?
    var color: Color = .primary

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(value)
                .font(.system(size: 32, weight: .semibold, design: .rounded))
                .monospacedDigit()
                .foregroundStyle(color)
                .contentTransition(.numericText())
            if let caption {
                Text(caption).font(.caption).foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }
}

struct StatRow: View {
    let label: String
    let value: String
    var valueColor: Color = .primary

    var body: some View {
        HStack {
            Text(label).foregroundStyle(.secondary)
            Spacer()
            Text(value).monospacedDigit().foregroundStyle(valueColor)
        }
        .font(.caption)
        .accessibilityElement(children: .combine)
    }
}

struct UsageBar: View {
    let value: Double
    var color: Color?
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { proxy in
            ZStack(alignment: .leading) {
                Capsule().fill(.white.opacity(0.08))
                Capsule()
                    .fill(LinearGradient(colors: [(color ?? Thresholds.level(for: value).color), (color ?? Thresholds.level(for: value).color).opacity(0.55)], startPoint: .leading, endPoint: .trailing))
                    .frame(width: max(4, proxy.size.width * min(1, max(0, value))))
            }
        }
        .frame(height: height)
        .accessibilityLabel(L("usage"))
        .accessibilityValue(Format.percent(value))
    }
}

struct StatusDot: View {
    let color: Color
    var body: some View {
        Circle()
            .fill(color)
            .frame(width: 8, height: 8)
            .shadow(color: color.opacity(0.8), radius: 5)
    }
}
