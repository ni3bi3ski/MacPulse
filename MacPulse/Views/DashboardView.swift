import SwiftUI

struct DashboardView: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    private let tileSpacing: CGFloat = 16
    private let contentPadding: CGFloat = 20

    private func columnWidth(for availableWidth: CGFloat) -> CGFloat {
        max(120, (availableWidth - tileSpacing * 2) / 3)
    }

    private var visibleCards: [DashboardCard] {
        settings.orderedCards.filter { settings.isVisible($0) }
    }

    private func tileWidth(for card: DashboardCard, columnWidth: CGFloat) -> CGFloat {
        let span = CGFloat(settings.cardSpan(for: card))
        return span * columnWidth + (span - 1) * tileSpacing
    }

    private func rows(columnWidth: CGFloat, availableWidth: CGFloat) -> [[DashboardCard]] {
        var result: [[DashboardCard]] = []
        var current: [DashboardCard] = []
        var used: CGFloat = 0

        for card in visibleCards {
            let width = tileWidth(for: card, columnWidth: columnWidth)
            let needed = current.isEmpty ? width : used + tileSpacing + width
            if !current.isEmpty && needed > availableWidth + 0.5 {
                result.append(current)
                current = [card]
                used = width
            } else {
                current.append(card)
                used = needed
            }
        }

        if !current.isEmpty {
            result.append(current)
        }
        return result
    }

    var body: some View {
        ZStack {
            background
            if let snapshot = store.snapshot {
                GeometryReader { geometry in
                    ScrollView {
                        VStack(spacing: 18) {
                            header(snapshot)
                            if visibleCards.isEmpty {
                                VStack(spacing: 12) {
                                    Image(systemName: "rectangle.3.group")
                                        .font(.system(size: 38, weight: .light))
                                        .foregroundStyle(.secondary)
                                    Text(L("dashboard.empty.title"))
                                        .font(.headline)
                                    Text(L("dashboard.empty.message"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                        .multilineTextAlignment(.center)
                                    Button(L("dashboard.showall")) {
                                        settings.showAllCards()
                                    }
                                    .buttonStyle(.borderedProminent)
                                }
                                .frame(maxWidth: .infinity, minHeight: 320)
                            } else {
                                tileGrid(snapshot, availableWidth: geometry.size.width - contentPadding * 2)
                            }
                        }
                        .padding(contentPadding)
                    }
                    .scrollIndicators(.hidden)
                }
            } else {
                ProgressView(L("loading"))
                    .controlSize(.large)
            }
        }
        .preferredColorScheme(colorScheme)
        .toolbarBackground(.hidden, for: .windowToolbar)
    }

    private func tileGrid(_ snapshot: SystemSnapshot, availableWidth: CGFloat) -> some View {
        let tileColumnWidth = columnWidth(for: availableWidth)
        let tileRows = rows(columnWidth: tileColumnWidth, availableWidth: availableWidth)
        return VStack(alignment: .leading, spacing: tileSpacing) {
            ForEach(tileRows.indices, id: \.self) { index in
                HStack(alignment: .top, spacing: tileSpacing) {
                    ForEach(tileRows[index]) { card in
                        ResizableTile(card: card, columnWidth: tileColumnWidth, spacing: tileSpacing) {
                            cardView(card, snapshot: snapshot)
                        }
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder
    private func cardView(_ card: DashboardCard, snapshot: SystemSnapshot) -> some View {
        switch card {
        case .cpu:
            CPUCard(stats: snapshot.cpu, history: store.history)
        case .memory:
            MemoryCard(stats: snapshot.memory, history: store.history)
        case .gpu:
            GPUCard(stats: snapshot.gpu)
        case .network:
            NetworkCard(stats: snapshot.network, history: store.history)
        case .disk:
            DiskCard(stats: snapshot.disk)
        case .battery:
            BatteryCard(stats: snapshot.battery)
        case .thermal:
            ThermalCard(stats: snapshot.thermal, history: store.history)
        case .system:
            SystemCard(stats: snapshot.system, history: store.history)
        case .processes:
            ProcessesCard(processes: snapshot.processes)
        }
    }

    private var background: some View {
        LinearGradient(
            colors: colorScheme == .light
                ? [Color(red: 0.94, green: 0.97, blue: 1.0), Color(red: 0.86, green: 0.93, blue: 0.98), Color(red: 0.93, green: 0.96, blue: 1.0)]
                : [Color(red: 0.03, green: 0.05, blue: 0.09), Color(red: 0.05, green: 0.09, blue: 0.14), Color(red: 0.02, green: 0.04, blue: 0.07)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .overlay(alignment: .topTrailing) {
            Circle()
                .fill(.cyan.opacity(0.12))
                .frame(width: 500, height: 500)
                .blur(radius: 120)
                .offset(x: 180, y: -240)
        }
        .overlay(alignment: .bottomLeading) {
            Circle()
                .fill(.purple.opacity(0.10))
                .frame(width: 420, height: 420)
                .blur(radius: 120)
                .offset(x: -160, y: 180)
        }
        .ignoresSafeArea()
    }

    private func headerControls(compact: Bool) -> some View {
        HStack(spacing: 10) {
            if let cpu = store.snapshot?.cpu.totalUsage {
                Pill(label: "CPU", value: Format.percent(cpu), color: Thresholds.level(for: cpu).color)
            }
            if let memory = store.snapshot?.memory.usageFraction {
                Pill(label: "RAM", value: Format.percent(memory), color: Thresholds.level(for: memory).color)
            }
            Menu {
                ForEach(settings.orderedCards) { card in
                    Menu(card.title) {
                        ForEach(DashboardCardSize.allCases) { size in
                            Button {
                                settings.setSize(size, for: card)
                            } label: {
                                Label(size.label, systemImage: settings.cardSize(for: card) == size ? "checkmark" : size.icon)
                            }
                        }
                        Divider()
                        Button(settings.isVisible(card) ? L("dashboard.hide") : L("dashboard.show")) {
                            settings.setVisible(card, !settings.isVisible(card))
                        }
                    }
                }
                Divider()
                Button(L("dashboard.showall")) {
                    settings.showAllCards()
                }
            } label: {
                ControlLabel(title: L("settings.dashboard"), icon: "rectangle.3.group", compact: compact)
            }
            .menuStyle(.borderlessButton)
            .fixedSize()

            Button {
                if let snapshot = store.snapshot { CSVExporter.export(snapshot) }
            } label: {
                ControlLabel(title: L("export.csv"), icon: "square.and.arrow.up", compact: compact)
            }
            .buttonStyle(.bordered)
            .help(L("export.csv"))

            SettingsLink {
                ControlLabel(title: L("settings"), icon: "gearshape", compact: compact)
            }
            .buttonStyle(.bordered)
        }
    }

    private func header(_ snapshot: SystemSnapshot) -> some View {
        HStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 5) {
                HStack(spacing: 9) {
                    Image(systemName: "waveform.path.ecg.rectangle.fill")
                        .font(.system(size: 22, weight: .semibold))
                        .foregroundStyle(.cyan)
                    Text("MacPulse")
                        .font(.system(size: 28, weight: .bold, design: .rounded))
                }
                HStack(spacing: 7) {
                    StatusDot(color: store.isRunning ? .green : .red)
                    Text(snapshot.system.model)
                    Text("·")
                    Text(snapshot.system.macOSVersion)
                    Text("·")
                    Text(L("uptime")) + Text(" ") + Text(Format.uptime(snapshot.system.uptime))
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }

            Spacer()

            ViewThatFits(in: .horizontal) {
                headerControls(compact: false)
                headerControls(compact: true)
            }
        }
        .padding(.horizontal, 4)
        .accessibilityElement(children: .contain)
    }
}

struct Pill: View {
    let label: String
    let value: String
    let color: Color

    var body: some View {
        HStack(spacing: 6) {
            Text(label).foregroundStyle(.secondary)
            Text(value).monospacedDigit().foregroundStyle(color)
        }
        .font(.caption.weight(.semibold))
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(.ultraThinMaterial, in: Capsule())
        .overlay(Capsule().stroke(color.opacity(0.25), lineWidth: 1))
        .accessibilityElement(children: .combine)
    }
}

private struct ControlLabel: View {
    let title: String
    let icon: String
    let compact: Bool

    var body: some View {
        if compact {
            Image(systemName: icon).help(title)
        } else {
            Label(title, systemImage: icon)
        }
    }
}

@MainActor
struct ResizableTile<Content: View>: View {
    let card: DashboardCard
    let columnWidth: CGFloat
    let spacing: CGFloat
    @ViewBuilder var content: () -> Content

    @Environment(SettingsStore.self) private var settings
    @State private var startHeight: CGFloat?
    @State private var startWidth: CGFloat?
    @State private var liveHeight: CGFloat?
    @State private var liveWidth: CGFloat?

    private let minHeight: CGFloat = 200
    private let maxHeight: CGFloat = 900
    private let minWidth: CGFloat = 200

    private var maxWidth: CGFloat {
        columnWidth * 3 + spacing * 2
    }

    private var committedWidth: CGFloat {
        let span = CGFloat(settings.cardSpan(for: card))
        return span * columnWidth + (span - 1) * spacing
    }

    var body: some View {
        let height = liveHeight ?? settings.cardHeight(for: card)
        let width = liveWidth ?? committedWidth
        content()
            .environment(\.cardHeight, height)
            .frame(width: width)
            .overlay(alignment: .bottomTrailing) { handle }
            .overlay(alignment: .topTrailing) { badge(width: width, height: height) }
    }

    private var handle: some View {
        Image(systemName: "arrow.up.left.and.arrow.down.right")
            .font(.system(size: 11, weight: .bold))
            .foregroundStyle(.secondary)
            .padding(10)
            .contentShape(Rectangle())
            .gesture(resizeGesture)
            .padding(4)
    }

    @ViewBuilder
    private func badge(width: CGFloat, height: CGFloat) -> some View {
        if liveHeight != nil || liveWidth != nil {
            Text("\(Int(width)) × \(Int(height)) px")
                .font(.caption.weight(.semibold))
                .monospacedDigit()
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(.thinMaterial, in: Capsule())
                .padding(12)
        }
    }

    private var resizeGesture: some Gesture {
        DragGesture(minimumDistance: 2, coordinateSpace: .global)
            .onChanged { value in
                if startHeight == nil {
                    startHeight = settings.cardHeight(for: card)
                    startWidth = committedWidth
                }
                let baseHeight = startHeight ?? 440
                let baseWidth = startWidth ?? committedWidth
                liveHeight = min(maxHeight, max(minHeight, baseHeight + value.translation.height))
                liveWidth = min(maxWidth, max(minWidth, baseWidth + value.translation.width))
            }
            .onEnded { _ in
                if let height = liveHeight {
                    settings.setHeight(height, for: card)
                }
                if let width = liveWidth {
                    var span = Double((width + spacing) / (columnWidth + spacing))
                    if abs(span - span.rounded()) < 0.1 {
                        span = span.rounded()
                    }
                    settings.setSpan(span, for: card)
                }
                startHeight = nil
                startWidth = nil
                liveHeight = nil
                liveWidth = nil
            }
    }
}
