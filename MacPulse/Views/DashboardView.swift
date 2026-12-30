import SwiftUI

struct DashboardView: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    private var rows: [[DashboardCard]] {
        var result: [[DashboardCard]] = []
        var current: [DashboardCard] = []
        var usedColumns = 0

        for card in settings.orderedCards where settings.isVisible(card) {
            let span = settings.cardSize(for: card).columns
            if !current.isEmpty && usedColumns + span > 3 {
                result.append(current)
                current = []
                usedColumns = 0
            }
            current.append(card)
            usedColumns += span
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
                ScrollView {
                    VStack(spacing: 18) {
                        header(snapshot)
                        if rows.isEmpty {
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
                            Grid(horizontalSpacing: 16, verticalSpacing: 16) {
                                ForEach(rows.indices, id: \.self) { index in
                                    GridRow {
                                        ForEach(rows[index]) { card in
                                            cardView(card, snapshot: snapshot)
                                                .gridCellColumns(settings.cardSize(for: card).columns)
                                        }
                                    }
                                }
                            }
                        }
                    }
                    .padding(20)
                }
                .scrollIndicators(.hidden)
            } else {
                ProgressView(L("loading"))
                    .controlSize(.large)
            }
        }
        .preferredColorScheme(colorScheme)
        .toolbarBackground(.hidden, for: .windowToolbar)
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
                    Label(L("settings.dashboard"), systemImage: "rectangle.3.group")
                }
                .menuStyle(.borderlessButton)
                .fixedSize()

                Button {
                    if let snapshot = store.snapshot { CSVExporter.export(snapshot) }
                } label: {
                    Label(L("export.csv"), systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.bordered)
                .help(L("export.csv"))

                SettingsLink {
                    Label(L("settings"), systemImage: "gearshape")
                }
                .buttonStyle(.bordered)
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
