import SwiftUI
import Charts

struct Sparkline: View {
    let values: [Double]
    var color: Color = .cyan
    var height: CGFloat = 54

    var body: some View {
        Chart(Array(values.enumerated()), id: \.offset) { entry in
            AreaMark(
                x: .value("Index", entry.offset),
                y: .value("Value", entry.element)
            )
            .foregroundStyle(LinearGradient(colors: [color.opacity(0.35), color.opacity(0.01)], startPoint: .top, endPoint: .bottom))
            .interpolationMethod(.catmullRom)

            LineMark(
                x: .value("Index", entry.offset),
                y: .value("Value", entry.element)
            )
            .foregroundStyle(color)
            .lineStyle(StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))
            .interpolationMethod(.catmullRom)
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .chartYScale(domain: 0...max(0.01, (values.max() ?? 1) * 1.15))
        .frame(height: height)
        .accessibilityHidden(true)
    }
}

struct TemperatureChart: View {
    let points: [HistoryPoint]
    var height: CGFloat = 90

    private var cpu: [(Date, Double)] {
        points.compactMap { point in point.cpuTemperature.map { (point.date, $0) } }
    }
    private var gpu: [(Date, Double)] {
        points.compactMap { point in point.gpuTemperature.map { (point.date, $0) } }
    }

    var body: some View {
        Chart {
            ForEach(Array(cpu.enumerated()), id: \.offset) { entry in
                LineMark(x: .value("Time", entry.element.0), y: .value("CPU", entry.element.1))
                    .foregroundStyle(.orange)
                    .interpolationMethod(.catmullRom)
            }
            ForEach(Array(gpu.enumerated()), id: \.offset) { entry in
                LineMark(x: .value("Time", entry.element.0), y: .value("GPU", entry.element.1))
                    .foregroundStyle(.purple)
                    .interpolationMethod(.catmullRom)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) {
                AxisGridLine().foregroundStyle(.white.opacity(0.06))
                AxisValueLabel().foregroundStyle(.secondary)
            }
        }
        .frame(height: height)
        .accessibilityLabel(L("chart.temperature"))
    }
}

struct NetworkChart: View {
    let points: [HistoryPoint]
    var height: CGFloat = 72

    var body: some View {
        Chart {
            ForEach(Array(points.enumerated()), id: \.offset) { entry in
                LineMark(x: .value("Time", entry.element.date), y: .value("Download", entry.element.download))
                    .foregroundStyle(.cyan)
                    .interpolationMethod(.catmullRom)
                LineMark(x: .value("Time", entry.element.date), y: .value("Upload", entry.element.upload))
                    .foregroundStyle(.pink)
                    .interpolationMethod(.catmullRom)
            }
        }
        .chartXAxis(.hidden)
        .chartYAxis(.hidden)
        .frame(height: height)
        .accessibilityLabel(L("chart.network"))
    }
}
