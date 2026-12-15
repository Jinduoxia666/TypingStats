import SwiftUI

struct TopAppView: View {
    var isActive: Bool = true

    @State private var groups: [DeviceAppStats] = []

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
                    Text("今日应用排行")
                        .font(.system(size: 18, weight: .bold))
                    Text("各应用键盘输入分布 · 可在设置中配置排除应用")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
                Spacer()
                let totalApps = groups.reduce(0) { $0 + $1.apps.count }
                if totalApps > 0 {
                    Text("共 \(totalApps) 个活跃应用")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .liquidGlassCard(cornerRadius: 999)
                }
            }

            Group {
                if groups.isEmpty {
                    VStack(spacing: 6) {
                        Image(systemName: "app.dashed").font(.largeTitle).foregroundStyle(.tertiary)
                        Text("今天还没有记录").foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        VStack(alignment: .leading, spacing: 18) {
                            ForEach(groups) { group in
                                deviceSection(group)
                            }
                        }
                        .padding(.trailing, 6)
                    }
                }
            }
            .padding(20)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGlassCard(cornerRadius: 22)
        }
        .padding(.top, 2)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .onAppear(perform: reload)
    }

    private var factor: Double { CharEstimate.factor }

    /// Only label each section with its device when there's more than one — with a
    /// single device the header would just be noise.
    private var showsDeviceHeaders: Bool { groups.count > 1 }

    private func chars(_ app: AppStat) -> Int {
        CharEstimate.characters(fromKeystrokes: app.keystrokes, factor: factor)
    }

    /// Global max across every device, so bar lengths are comparable device-to-device.
    private var maxTotal: Int {
        max(groups.flatMap { $0.apps }.map(chars).max() ?? 1, 1)
    }

    private func deviceSection(_ group: DeviceAppStats) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if showsDeviceHeaders {
                HStack(spacing: 6) {
                    Circle()
                        .fill(DeviceColor.palette(for: groups.filter { !$0.isSelf }.map(\.id))[group.id] ?? LiquidGlassTheme.chartSky)
                        .frame(width: 8, height: 8)
                    Text(group.isSelf ? "\(group.deviceName)（本机）" : group.deviceName)
                        .fontWeight(.semibold)
                }
                .font(.subheadline)
                .foregroundStyle(.secondary)
            }
            ForEach(Array(group.apps.enumerated()), id: \.element.bundleId) { index, app in
                row(rank: index + 1, index: index, app: app)
            }
        }
    }

    private func row(rank: Int, index: Int, app: AppStat) -> some View {
        let barColor = DeviceColor.appColor(at: index)
        return HStack(spacing: 14) {
            Text("\(rank)")
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(width: 20, alignment: .trailing)

            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text(app.appName)
                        .font(.system(size: 12, weight: .semibold))
                        .lineLimit(1)
                    Spacer()
                    Text("\(chars(app).formatted()) 字")
                        .font(.system(size: 12, weight: .medium, design: .monospaced))
                        .monospacedDigit()
                        .foregroundStyle(.secondary)
                        .frame(width: 80, alignment: .trailing)
                }
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Color.primary.opacity(0.06))
                        Capsule()
                            .fill(barColor.opacity(0.85))
                            .frame(width: max(6, geo.size.width * CGFloat(chars(app)) / CGFloat(maxTotal)))
                    }
                }
                .frame(height: 10)
            }
        }
        .padding(.vertical, 6)
    }

    private func reload() {
        DispatchQueue.global(qos: .userInitiated).async {
            let result = MergedStats().topAppsTodayByDevice(limit: 10)
            DispatchQueue.main.async {
                groups = result
            }
        }
    }
}
