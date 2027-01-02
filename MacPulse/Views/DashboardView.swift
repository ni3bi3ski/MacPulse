import SwiftUI
import UniformTypeIdentifiers

struct DashboardView: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(\.colorScheme) private var colorScheme

    @State private var draggedCard: DashboardCard?

    private let columns = [GridItem(.adaptive(minimum: 310, maximum: 520), spacing: 16)]

    var body: some View {
        ZStack {
            background
            if let snapshot = store.snapshot {
                ScrollView {
                    VStack(spacing: 18) {
                        header(snapshot)
                        LazyVGrid(columns: columns, alignment: .leading, spacing: 16) {
                            ForEach(settings.orderedCards.filter { settings.isVisible($0) }) { card in
                                self.card(for: card, snapshot: snapshot)
                                    .onDrag {
                                        draggedCard = card
                                        return NSItemProvider(object: card.rawValue as NSString)
                                    }
                                    .onDrop(of: [.text], delegate: CardDropDelegate(target: card, settings: settings, dragged: $draggedCard))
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

    @ViewBuilder
    private func card(for card: DashboardCard, snapshot: SystemSnapshot) -> some View {
        switch card {
        case .cpu: CPUCard(stats: snapshot.cpu, history: store.history)
        case .memory: MemoryCard(stats: snapshot.memory, history: store.history)
        case .gpu: GPUCard(stats: snapshot.gpu)
        case .network: NetworkCard(stats: snapshot.network, history: store.history)
        case .disk: DiskCard(stats: snapshot.disk)
        case .battery: BatteryCard(stats: snapshot.battery)
        case .bluetooth: BluetoothCard(stats: snapshot.bluetooth)
        case .thermal: ThermalCard(stats: snapshot.thermal, history: store.history)
        case .system: SystemCard(stats: snapshot.system, history: store.history)
        case .alerts: AlertsCard(entries: store.alerts)
        case .processes: ProcessesCard(processes: snapshot.processes)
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

            HStack(spacing: 10) {
                if let cpu = store.snapshot?.cpu.totalUsage {
                    Pill(label: "CPU", value: Format.percent(cpu), color: Thresholds.level(for: cpu).color)
                }
                if let memory = store.snapshot?.memory.usageFraction {
                    Pill(label: "RAM", value: Format.percent(memory), color: Thresholds.level(for: memory).color)
                }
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

struct CardDropDelegate: DropDelegate {
    let target: DashboardCard
    let settings: SettingsStore
    @Binding var dragged: DashboardCard?

    func dropEntered(info: DropInfo) {
        guard let dragged, dragged != target else { return }
        let targetCard = target
        Task { @MainActor in
            settings.moveCard(dragged, before: targetCard)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }

    func performDrop(info: DropInfo) -> Bool {
        dragged = nil
        return true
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
