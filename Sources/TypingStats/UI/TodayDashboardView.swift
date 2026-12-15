import SwiftUI
import Charts
import Combine

/// Keeps live headline updates isolated from navigation and inactive pages.
struct TodayDashboardView: View {
    var isActive: Bool = true

    private enum Period: Int, CaseIterable {
        case today = 1, week = 7, month = 30

        var title: String {
            switch self {
            case .today: return "今日"
            case .week: return "近7天"
            case .month: return "近30天"
            }
        }
    }

    @EnvironmentObject private var model: DashboardStatsModel
    @Environment(\.colorScheme) private var colorScheme
    @State private var todayHours: [DeviceHourBreakdown] = []
    @State private var recentDays: [DeviceDayBreakdown] = []
    @State private var period: Period = .today
    @State private var hoveredIndex: Int?
    @State private var lastReloadedCounts: (local: Int, others: Int) = (-1, -1)
    @State private var lastReloadedDate = ""
    @State private var isReloadingToday = false
    @State private var needsTodayReload = false
    private let refreshTimer = Timer.publish(every: 3, on: .main, in: .common).autoconnect()

    private var periodItems: [LiquidGlassTabItem<Period>] {
        Period.allCases.map { LiquidGlassTabItem(id: $0, title: $0.title) }
    }

    var body: some View {
        if isActive {
            GeometryReader { geometry in
                let compact = geometry.size.height < 420
                VStack(alignment: .leading, spacing: compact ? 12 : 16) {
                    header(compact: compact)
                    HStack(spacing: 12) {
                        statTile(
                            "本机 · \(stats.devices.first(where: { $0.isSelf })?.name ?? DeviceIdentity.name)",
                            value: chars(stats.todayKeystrokes),
                            unit: "字",
                            icon: "desktopcomputer",
                            iconTint: .primary,
                            iconBackground: LiquidGlassTheme.pillFill(colorScheme),
                            compact: compact,
                            comparison: comparison(isSelf: true)
                        )
                        statTile(
                            otherDevicesTitle,
                            value: chars(stats.otherDevicesTodayKeystrokes),
                            unit: "字",
                            icon: "iphone",
                            iconTint: LiquidGlassTheme.chartViolet,
                            iconBackground: LiquidGlassTheme.chartViolet.opacity(0.12),
                            compact: compact,
                            comparison: comparison(isSelf: false)
                        )
                        statTile(
                            "iCloud 同步设备",
                            value: stats.deviceCount,
                            unit: "台",
                            icon: "icloud",
                            iconTint: LiquidGlassTheme.chartSky,
                            iconBackground: LiquidGlassTheme.chartSky.opacity(0.12),
                            compact: compact
                        )
                    }
                    trendSection(compact: compact)
                }
                .frame(width: geometry.size.width, height: geometry.size.height, alignment: .topLeading)
            }
            .onAppear(perform: reloadToday)
            .onReceive(refreshTimer) { _ in
                guard stats.todayKeystrokes != lastReloadedCounts.local
                    || stats.otherDevicesTodayKeystrokes != lastReloadedCounts.others
                    || lastReloadedDate != StatsService.dateKey(for: Date()) else { return }
                reloadToday()
            }
            .onChange(of: period) { _ in hoveredIndex = nil }
        } else {
            Color.clear
        }
    }

    private func header(compact: Bool) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 2) {
                Text("今天的输入 · 已合并 iCloud 多设备")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(.secondary)
                HStack(alignment: .firstTextBaseline, spacing: 10) {
                    GlassCounterText(
                        text: chars(stats.todayKeystrokesMerged).formatted(),
                        font: .system(size: compact ? 44 : 52, weight: .bold)
                    )
                    .frame(height: compact ? 44 : 52)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    Text("字")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.secondary)
                    if let overall = overallComparison {
                        Text(overall.text + " 较昨日")
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(overall.color)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 3)
                            .background(overall.color.opacity(0.12), in: Capsule())
                            .padding(.leading, 2)
                    }
                }
            }
            Spacer(minLength: 12)
            Label(Self.dateFormatter.string(from: Date()), systemImage: "calendar")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .liquidGlassCard(cornerRadius: 999)
        }
    }

    private func statTile(
        _ title: String,
        value: Int,
        unit: String,
        icon: String,
        iconTint: Color,
        iconBackground: Color,
        compact: Bool,
        comparison: (text: String, color: Color)? = nil
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: compact ? 17 : 19, weight: .medium))
                .foregroundStyle(iconTint)
                .frame(width: compact ? 38 : 44, height: compact ? 38 : 44)
                .background(iconBackground, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
                Text("\(value.formatted()) \(unit)")
                    .font(.system(size: compact ? 18 : 20, weight: .bold))
                    .monospacedDigit()
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
            }
            Spacer(minLength: 0)
            VStack(alignment: .trailing, spacing: 2) {
                if let comparison {
                    Text(comparison.text)
                        .fontWeight(.semibold)
                        .foregroundStyle(comparison.color)
                    Text("较昨日").foregroundStyle(.secondary)
                } else {
                    if let latest = stats.devices.filter({ !$0.isSelf }).map(\.updatedAt).max() {
                        TimelineView(.periodic(from: .now, by: 60)) { context in
                            let elapsed = context.date.timeIntervalSince(latest)
                            Text(elapsed < 60 ? "刚刚同步" : latest.formatted(.relative(presentation: .numeric, unitsStyle: .abbreviated).locale(Locale(identifier: "zh_CN"))))
                                .help("其他设备最近更新")
                        }
                    }
                    Text("含本机").foregroundStyle(.secondary)
                }
            }
            .font(.system(size: 11, weight: .medium))
            .lineLimit(1)
            .minimumScaleFactor(0.7)
        }
        .padding(15)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: 18)
    }

    private func trendSection(compact: Bool) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 16) {
                Text(period == .today ? "今日输入趋势" : "\(period.title)输入趋势")
                    .font(.system(size: 15, weight: .semibold))
                deviceLegend
                Spacer()
                LiquidGlassTabs(items: periodItems, selection: $period, compact: compact)
            }
            trendChart
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .liquidGlassCard(cornerRadius: 22)
    }

    private var trendChart: some View {
        let points = chartPoints
        let maximum = Int(Double(max(points.map(\.chars).max() ?? 0, 100)) * 1.15)
        return Chart {
            ForEach(points) { point in
                AreaMark(x: .value("时间", point.index), y: .value("字数", point.chars),
                         series: .value("设备", point.deviceId), stacking: .unstacked)
                    .foregroundStyle(LinearGradient(colors: [point.color.opacity(0.24), point.color.opacity(0.01)],
                                                    startPoint: .top, endPoint: .bottom))
                    .interpolationMethod(.linear)
                LineMark(x: .value("时间", point.index), y: .value("字数", point.chars),
                         series: .value("设备", point.deviceId))
                    .foregroundStyle(point.color)
                    .lineStyle(StrokeStyle(lineWidth: 2.2, lineCap: .round))
                    .interpolationMethod(.linear)
            }
            if let hoveredIndex {
                RuleMark(x: .value("时间", hoveredIndex))
                    .foregroundStyle(Color.secondary.opacity(0.45))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                ForEach(points.filter { $0.index == hoveredIndex }) { point in
                    PointMark(x: .value("时间", point.index), y: .value("字数", point.chars))
                        .foregroundStyle(point.color)
                        .symbolSize(48)
                }
            }
        }
        .chartXScale(domain: 0...(period == .today ? 23 : period.rawValue - 1))
        .chartYScale(domain: 0...maximum)
        .chartXAxis {
            AxisMarks(values: axisIndices) { value in
                AxisValueLabel {
                    if let index = value.as(Int.self) { Text(axisLabel(index)).font(.system(size: 10, design: .monospaced)) }
                }
            }
        }
        .chartYAxis {
            AxisMarks(position: .leading, values: [0, maximum / 3, maximum * 2 / 3, maximum]) { _ in
                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.5, dash: [3, 3]))
                    .foregroundStyle(.secondary.opacity(0.2))
                AxisValueLabel().font(.system(size: 10, design: .monospaced))
            }
        }
        .chartOverlay { proxy in
            GeometryReader { geometry in
                Rectangle().fill(.clear).contentShape(Rectangle())
                    .onContinuousHover { phase in
                        switch phase {
                        case .active(let location):
                            let plot = geometry[proxy.plotAreaFrame]
                            guard plot.contains(location) else { hoveredIndex = nil; return }
                            hoveredIndex = proxy.value(atX: location.x - plot.minX, as: Double.self)
                                .map { min(max(Int($0.rounded()), 0), period == .today ? 23 : period.rawValue - 1) }
                        case .ended: hoveredIndex = nil
                        }
                    }
            }
        }
        .overlay(alignment: .topTrailing) {
            if let hoveredIndex {
                VStack(alignment: .leading, spacing: 6) {
                    Text(axisLabel(hoveredIndex))
                        .fontWeight(.semibold)
                        .foregroundStyle(.secondary)
                    ForEach(points.filter { $0.index == hoveredIndex }) { point in
                        HStack(spacing: 6) {
                            Circle().fill(point.color).frame(width: 8, height: 8)
                            Text(point.deviceName).lineLimit(1)
                            Spacer(minLength: 8)
                            Text("\(point.chars.formatted()) 字")
                                .fontWeight(.semibold)
                                .monospacedDigit()
                        }
                    }
                }
                .font(.caption)
                .padding(11)
                .frame(width: 185)
                .liquidGlassCard(cornerRadius: 14, elevated: true)
                .allowsHitTesting(false)
                .padding(6)
            }
        }
        .padding(.top, 12)
        .frame(minHeight: 60, maxHeight: .infinity)
    }

    private var deviceLegend: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 12) {
                ForEach(devices) { device in
                    HStack(spacing: 5) {
                        Circle().fill(device.color).frame(width: 8, height: 8)
                        Text(device.name).lineLimit(1)
                    }
                }
            }
            Text("\(devices.count) 台设备")
        }
        .font(.system(size: 11, weight: .medium))
        .foregroundStyle(.secondary)
    }

    private var otherDevicesTitle: String {
        let others = stats.devices.filter { !$0.isSelf }
        guard others.count == 1, let device = others.first else { return "其他设备" }
        return "其他设备 · \(device.name)"
    }

    private var stats: DashboardStatsSnapshot { model.snapshot }
    private var selectedDays: [DeviceDayBreakdown] { Array(recentDays.suffix(period.rawValue)) }

    private func chars(_ keystrokes: Int) -> Int {
        CharEstimate.characters(fromKeystrokes: keystrokes, factor: stats.keystrokesPerCharacter)
    }

    private var overallComparison: (text: String, color: Color)? {
        guard recentDays.count >= 2 else { return nil }
        let yesterday = recentDays[recentDays.count - 2].totalKeystrokes
        let current = stats.todayKeystrokesMerged
        guard yesterday > 0 else { return nil }
        let percent = (Double(current) / Double(yesterday) - 1) * 100
        if abs(percent) < 0.5 { return nil }
        return (
            String(format: "%@ %.0f%%", percent > 0 ? "↑" : "↓", abs(percent)),
            percent > 0 ? LiquidGlassTheme.chartEmerald : .red
        )
    }

    private func comparison(isSelf: Bool) -> (text: String, color: Color) {
        guard recentDays.count >= 2 else { return ("—", .secondary) }
        let yesterday = recentDays[recentDays.count - 2].segments
            .filter { $0.isSelf == isSelf }.reduce(0) { $0 + $1.keystrokes }
        let current = isSelf ? stats.todayKeystrokes : stats.otherDevicesTodayKeystrokes
        guard yesterday > 0 else { return (current > 0 ? "新增" : "—", .secondary) }
        let percent = (Double(current) / Double(yesterday) - 1) * 100
        if abs(percent) < 0.5 { return ("持平", .secondary) }
        return (
            String(format: "%@ %.0f%%", percent > 0 ? "↑" : "↓", abs(percent)),
            percent > 0 ? LiquidGlassTheme.chartEmerald : .red
        )
    }

    private var devices: [ChartDevice] {
        var result = [DeviceIdentity.id: ChartDevice(id: DeviceIdentity.id, name: "本机", isSelf: true)]
        if period == .today {
            for segment in todayHours.flatMap(\.segments) {
                result[segment.deviceId] = ChartDevice(id: segment.deviceId, name: segment.isSelf ? "本机" : segment.deviceName, isSelf: segment.isSelf)
            }
        } else {
            for segment in selectedDays.flatMap(\.segments) {
                result[segment.deviceId] = ChartDevice(id: segment.deviceId, name: segment.isSelf ? "本机" : segment.deviceName, isSelf: segment.isSelf)
            }
        }
        let colors = DeviceColor.palette(for: result.values.filter { !$0.isSelf }.map(\.id))
        return result.values.sorted { $0.isSelf != $1.isSelf ? $0.isSelf : $0.name < $1.name }.map { device in
            var device = device
            device.color = colors[device.id] ?? LiquidGlassTheme.chartSky
            return device
        }
    }

    private var chartPoints: [TrendPoint] {
        devices.flatMap { device in
            if period == .today {
                return todayHours.map { hour in
                    TrendPoint(index: hour.hour, device: device,
                               chars: chars(hour.segments.first { $0.deviceId == device.id }?.keystrokes ?? 0))
                }
            }
            return selectedDays.enumerated().map { index, day in
                TrendPoint(index: index, device: device,
                           chars: chars(day.segments.first { $0.deviceId == device.id }?.keystrokes ?? 0))
            }
        }
    }

    private var axisIndices: [Int] {
        switch period {
        case .today: return Array(stride(from: 0, through: 21, by: 3))
        case .week: return Array(0..<7)
        case .month: return [0, 5, 10, 15, 20, 25, 29]
        }
    }

    private func axisLabel(_ index: Int) -> String {
        if period == .today { return String(format: "%02d:00", index) }
        let days = selectedDays
        guard days.indices.contains(index) else { return "" }
        return String(days[index].date.suffix(5)).replacingOccurrences(of: "-", with: "/")
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 EEEE"
        return formatter
    }()

    private func reloadToday() {
        guard !isReloadingToday else { needsTodayReload = true; return }
        isReloadingToday = true
        lastReloadedCounts = (stats.todayKeystrokes, stats.otherDevicesTodayKeystrokes)
        lastReloadedDate = StatsService.dateKey(for: Date())
        DispatchQueue.global(qos: .userInitiated).async {
            let merged = MergedStats()
            let hours = merged.todayHoursByDevice()
            let days = merged.recentDaysByDevice(30)
            DispatchQueue.main.async {
                todayHours = hours
                recentDays = days
                isReloadingToday = false
                if needsTodayReload { needsTodayReload = false; reloadToday() }
            }
        }
    }
}

private struct ChartDevice: Identifiable {
    let id: String
    let name: String
    let isSelf: Bool
    var color = LiquidGlassTheme.chartSky
}

private struct TrendPoint: Identifiable {
    let index: Int
    let device: ChartDevice
    let chars: Int
    var id: String { "\(index)-\(device.id)" }
    var deviceId: String { device.id }
    var deviceName: String { device.name }
    var color: Color { device.color }
}
