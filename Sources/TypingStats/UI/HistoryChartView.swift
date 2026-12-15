import SwiftUI
import Charts

struct HistoryChartView: View {
    var isActive: Bool = true

    @State private var days: [DeviceDayBreakdown] = []
    @State private var colors: [String: Color] = [:]
    @State private var range = 7
    @State private var selectedDate: String?
    @State private var isReloading = false
    @State private var pendingRange: Int?

    private let rangeItems: [LiquidGlassTabItem<Int>] = [
        LiquidGlassTabItem(id: 7, title: "7 天"),
        LiquidGlassTabItem(id: 30, title: "30 天"),
        LiquidGlassTabItem(id: 90, title: "90 天")
    ]

    var body: some View {
        if isActive {
            content
        } else {
            Color.clear
        }
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("历史趋势")
                        .font(.system(size: 18, weight: .bold))
                    Text("按设备堆叠的每日估算字数柱状图")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                LiquidGlassTabs(items: rangeItems, selection: $range)
            }

            VStack(alignment: .leading, spacing: 14) {
                if days.allSatisfy({ $0.totalKeystrokes == 0 }) {
                    emptyState
                } else {
                    chart
                    Divider().opacity(0.4)
                    totals
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGlassCard(cornerRadius: 22)
        }
        .padding(.top, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: reload)
        .onChange(of: range) { _ in reload() }
    }

    private var factor: Double { CharEstimate.factor }

    private var chart: some View {
        ZStack(alignment: .topTrailing) {
            Chart(chartSegments) { segment in
                BarMark(
                    x: .value("日期", segment.date),
                    y: .value("字数", chars(segment.keystrokes))
                )
                .foregroundStyle(segmentColor(segment).opacity(0.9))
                .cornerRadius(4)
            }
            .chartXAxis {
                AxisMarks(values: axisDates) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(.secondary.opacity(0.18))
                    AxisValueLabel {
                        if let key = value.as(String.self) {
                            Text(shortLabel(key))
                        }
                    }
                }
            }
            .chartYAxis {
                AxisMarks(position: .leading, values: .automatic(desiredCount: 4)) { _ in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                        .foregroundStyle(.secondary.opacity(0.2))
                    AxisValueLabel()
                }
            }
            .chartOverlay { proxy in
                GeometryReader { geo in
                    Rectangle()
                        .fill(.clear)
                        .contentShape(Rectangle())
                        .onContinuousHover { phase in
                            switch phase {
                            case .active(let location):
                                let frame = geo[proxy.plotAreaFrame]
                                let x = location.x - frame.origin.x
                                selectedDate = proxy.value(atX: x, as: String.self)
                            case .ended:
                                selectedDate = nil
                            }
                        }
                }
            }

            if let selectedDay {
                tooltip(for: selectedDay)
            }
        }
        .frame(minHeight: 220, maxHeight: .infinity)
    }

    private var axisDates: [String] {
        let all = days.map(\.date)
        guard all.count > 10 else { return all }
        let strideStep = max(all.count / 7, 1)
        return stride(from: 0, to: all.count, by: strideStep).map { all[$0] }
    }

    private var totals: some View {
        let totalKeys = days.reduce(0) { $0 + $1.totalKeystrokes }
        let total = CharEstimate.characters(fromKeystrokes: totalKeys, factor: factor)
        let activeDays = days.filter { $0.totalKeystrokes > 0 }.count
        let average = activeDays > 0 ? total / activeDays : 0
        return HStack(spacing: 28) {
            totalItem("周期字数合计", total)
            totalItem("日均字数（有记录）", average)
            Spacer()
            deviceLegend
        }
    }

    private func totalItem(_ label: String, _ value: Int) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .foregroundStyle(.secondary)
                .font(.caption)
            GlassCounterText(
                text: "\(value.formatted()) 字",
                font: .system(size: 18, weight: .bold, design: .rounded)
            )
        }
    }

    private var deviceLegend: some View {
        let uniqueDevices: [(id: String, name: String, isSelf: Bool)] = {
            var seen = Set<String>()
            var result: [(String, String, Bool)] = []
            for seg in chartSegments where !seen.contains(seg.deviceId) {
                seen.insert(seg.deviceId)
                result.append((seg.deviceId, seg.isSelf ? "本机" : seg.deviceName, seg.isSelf))
            }
            return result.sorted { $0.2 != $1.2 ? $0.2 : $0.1 < $1.1 }
        }()

        return HStack(spacing: 12) {
            ForEach(uniqueDevices, id: \.id) { device in
                HStack(spacing: 5) {
                    RoundedRectangle(cornerRadius: 2.5)
                        .fill(colors[device.id] ?? LiquidGlassTheme.chartSky)
                        .frame(width: 9, height: 9)
                    Text(device.name)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private var chartSegments: [DeviceDayStat] {
        days.flatMap(\.segments)
    }

    private var selectedDay: DeviceDayBreakdown? {
        guard let selectedDate else { return nil }
        return days.first { $0.date == selectedDate && $0.totalKeystrokes > 0 }
    }

    private func chars(_ keystrokes: Int) -> Int {
        CharEstimate.characters(fromKeystrokes: keystrokes, factor: factor)
    }

    private func segmentColor(_ segment: DeviceDayStat) -> Color {
        colors[segment.deviceId] ?? LiquidGlassTheme.chartSky
    }

    private func tooltip(for day: DeviceDayBreakdown) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(shortLabel(day.date))
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundStyle(.secondary)
            ForEach(day.segments) { segment in
                HStack(spacing: 6) {
                    Circle()
                        .fill(segmentColor(segment))
                        .frame(width: 7, height: 7)
                    Text(segment.isSelf ? "本机" : segment.deviceName)
                    Spacer()
                    Text("\(chars(segment.keystrokes).formatted()) 字")
                        .monospacedDigit()
                }
            }
            Divider().opacity(0.4)
            HStack {
                Text("合计")
                Spacer()
                Text("\(chars(day.totalKeystrokes).formatted()) 字")
                    .monospacedDigit()
            }
            .fontWeight(.semibold)
        }
        .font(.caption)
        .padding(11)
        .frame(width: 184)
        .liquidGlassCard(cornerRadius: 14, elevated: true)
        .allowsHitTesting(false)
        .padding(6)
    }

    private var emptyState: some View {
        VStack(spacing: 6) {
            Image(systemName: "chart.bar.xaxis").font(.largeTitle).foregroundStyle(.tertiary)
            Text("这段时间还没有记录").foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func reload() {
        let requestedRange = range
        guard !isReloading else {
            pendingRange = requestedRange
            return
        }
        startReload(range: requestedRange)
    }

    private func startReload(range requestedRange: Int) {
        isReloading = true
        DispatchQueue.global(qos: .userInitiated).async {
            let result = MergedStats().recentDaysByDevice(requestedRange)
            DispatchQueue.main.async {
                if range == requestedRange {
                    days = result
                    colors = DeviceColor.palette(for: result.flatMap(\.segments).filter { !$0.isSelf }.map(\.deviceId))
                    selectedDate = nil
                }
                isReloading = false
                if let nextRange = pendingRange {
                    pendingRange = nil
                    if nextRange != requestedRange || range != requestedRange {
                        startReload(range: nextRange)
                    }
                }
            }
        }
    }

    /// "2026-06-18" → "06/18"
    private func shortLabel(_ key: String) -> String {
        String(key.suffix(5)).replacingOccurrences(of: "-", with: "/")
    }
}
