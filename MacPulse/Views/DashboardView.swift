import SwiftUI

struct DashboardView: View {
    @Environment(SnapshotStore.self) private var store
    @Environment(SettingsStore.self) private var settings
    @Environment(\.colorScheme) private var colorScheme
    @State private var draggedID: String?
    @State private var resizeStart: CGSize?

    private let gap: CGFloat = 16
    private var visible: [DashboardCard] {
        settings.orderedCards.filter { settings.isVisible($0) }
    }

    private func width(_ card: DashboardCard, available: CGFloat) -> CGFloat {
        let base = max(1, (available - 2 * gap) / 3)
        return min(available, max(min(310, available), base * CGFloat(settings.cardSpan(for: card))))
    }

    private func rows(available: CGFloat) -> [[DashboardCard]] {
        var result: [[DashboardCard]] = []
        var row: [DashboardCard] = []
        var used: CGFloat = 0
        for card in visible {
            let next = width(card, available: available)
            if !row.isEmpty && used + gap + next > available + 0.5 {
                result.append(row)
                row = []
                used = 0
            }
            used += (row.isEmpty ? 0 : gap) + next
            row.append(card)
        }
        if !row.isEmpty { result.append(row) }
        return result
    }

    var body: some View {
        GeometryReader { proxy in
            let available = max(1, proxy.size.width - 40)
            ScrollView {
                VStack(alignment: .leading, spacing: gap) {
                    ViewThatFits(in: .horizontal) {
                        HStack { title; Spacer(); controls }
                        VStack(alignment: .leading, spacing: 10) { title; controls }
                    }
                    if let snapshot = store.snapshot {
                        ForEach(rows(available: available), id: \.self) { row in
                            HStack(alignment: .top, spacing: gap) {
                                ForEach(row) { card in
                                    tile(card, snapshot: snapshot, available: available)
                                }
                                Spacer(minLength: 0)
                            }
                        }
                    } else {
                        ProgressView(L("loading"))
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity, alignment: .topLeading)
            }
        }
        .background(colorScheme == .dark ? Color(red: 0.035, green: 0.055, blue: 0.085) : Color(red: 0.94, green: 0.97, blue: 1))
        .onAppear {
            let saved = UserDefaults.standard.stringArray(forKey: SettingsStore.Keys.cardOrder) ?? []
            let valid = DashboardCard.allCases.map(\.rawValue)
            var seen = Set<String>()
            settings.cardOrder = (saved + valid).filter { valid.contains($0) && seen.insert($0).inserted }
        }
    }

    private var title: some View {
        Label("MacPulse", systemImage: "waveform.path.ecg.rectangle.fill")
            .font(.largeTitle.bold())
    }

    private var controls: some View {
        HStack {
            Button("Eksport historii CSV") { HistoryExporter.presentExport(points: store.archive) }
                .disabled(store.archive.isEmpty)
            SettingsLink { Label(L("settings"), systemImage: "gearshape") }
        }
    }

    private func tile(_ card: DashboardCard, snapshot: SystemSnapshot, available: CGFloat) -> some View {
        let tileWidth = width(card, available: available)
        let tileHeight = min(900, max(240, settings.cardHeight(for: card)))
        return VStack(spacing: 8) {
            HStack {
                Image(systemName: "line.3.horizontal")
                    .padding(6)
                    .contentShape(Rectangle())
                    .draggable(card.rawValue) { Text(card.title).padding() }
                    .simultaneousGesture(TapGesture().onEnded { draggedID = nil })
                    .help("Przeciągnij ten uchwyt na inny kafelek")
                Text(card.title).font(.caption).foregroundStyle(.secondary)
                Spacer()
                Menu {
                    ForEach(DashboardCardSize.allCases) { size in
                        Button(size.label) { settings.setSize(size, for: card) }
                    }
                    Button("Ukryj") { settings.setVisible(card, false) }
                } label: { Image(systemName: "ellipsis") }
                .menuStyle(.borderlessButton)
                .fixedSize()
            }
            ScrollView {
                content(card, snapshot: snapshot)
                    .frame(maxWidth: .infinity, alignment: .topLeading)
            }
            HStack {
                Spacer()
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .padding(6)
                    .contentShape(Rectangle())
                    .gesture(DragGesture(minimumDistance: 1)
                        .onChanged { value in
                            if resizeStart == nil { resizeStart = CGSize(width: tileWidth, height: tileHeight) }
                        }
                        .onEnded { value in
                            let start = resizeStart ?? CGSize(width: tileWidth, height: tileHeight)
                            let base = max(1, (available - 2 * gap) / 3)
                            let newWidth = min(available, max(min(310, available), start.width + value.translation.width))
                            settings.setSpan(Double(newWidth / base), for: card)
                            settings.setHeight(min(900, max(240, start.height + value.translation.height)), for: card)
                            resizeStart = nil
                        })
                    .help("Przeciągnij, aby zmienić rozmiar; rozmiar zostanie zastosowany po puszczeniu")
            }
        }
        .frame(width: tileWidth, height: tileHeight, alignment: .top)
        .background(.quaternary.opacity(0.15), in: RoundedRectangle(cornerRadius: 18))
        .dropDestination(for: String.self) { items, _ in
            guard let raw = items.first,
                  let moving = DashboardCard(rawValue: raw), moving != card,
                  settings.cardOrder.contains(raw),
                  let target = settings.cardOrder.firstIndex(of: card.rawValue) else { return false }
            var order = settings.cardOrder
            order.removeAll { $0 == raw }
            order.insert(raw, at: min(target, order.count))
            settings.cardOrder = order
            draggedID = nil
            return true
        }
    }

    @ViewBuilder
    private func content(_ card: DashboardCard, snapshot: SystemSnapshot) -> some View {
        switch card {
        case .cpu: CPUCard(stats: snapshot.cpu, history: store.history)
        case .memory: MemoryCard(stats: snapshot.memory, history: store.history)
        case .gpu: GPUCard(stats: snapshot.gpu)
        case .network: NetworkCard(stats: snapshot.network, history: store.history)
        case .disk: DiskCard(stats: snapshot.disk)
        case .battery: BatteryCard(stats: snapshot.battery)
        case .bluetooth: BluetoothCard(stats: snapshot.bluetooth)
        case .thermal:
            if snapshot.thermal.cpuTemperature == nil && snapshot.thermal.gpuTemperature == nil {
                VStack(alignment: .leading, spacing: 12) {
                    Label("Termika", systemImage: "thermometer.medium").font(.headline)
                    Text("Temperatury CPU i GPU są niedostępne.").font(.callout)
                    Text("Stan termiczny: \(snapshot.thermal.thermalState)").font(.caption)
                    Text("Brak odczytu czujników nie oznacza temperatury 0°C.").font(.caption).foregroundStyle(.secondary)
                }
                .padding(18)
            } else {
                ThermalCard(stats: snapshot.thermal, history: store.history)
            }
        case .system: SystemCard(stats: snapshot.system, history: store.history)
        case .alerts: AlertsCard(entries: store.alerts)
        case .processes: ProcessesCard(processes: snapshot.processes)
        }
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
    }
}
