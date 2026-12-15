import SwiftUI

struct NetworkSpeedTestView: View {
    var isActive: Bool = true

    @StateObject private var model = NetworkSpeedTestModel()
    @AppStorage("networkSpeedTestMaxRuntimeSeconds") private var testDurationSeconds =
        NetworkSpeedTestService.defaultTestDurationSeconds
    @Environment(\.colorScheme) private var colorScheme
    @State private var pulse = false

    var body: some View {
        if isActive {
            content
        } else {
            Color.clear
        }
    }

    private var content: some View {
        GeometryReader { geometry in
            ScrollView {
                VStack(spacing: 20) {
                    header
                    resultCards
                    statusCard
                    controls
                }
                .padding(.vertical, 12)
                .frame(maxWidth: 740, minHeight: geometry.size.height)
                .frame(maxWidth: .infinity)
            }
        }
        .onChange(of: model.isRunning) { running in
            if running {
                withAnimation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true)) {
                    pulse = true
                }
            } else {
                withAnimation(.easeOut(duration: 0.2)) {
                    pulse = false
                }
            }
        }
    }

    private var header: some View {
        VStack(spacing: 8) {
            Text("macOS 内置 networkQuality 引擎")
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(.secondary)
                .padding(.horizontal, 12)
                .padding(.vertical, 5)
                .background(LiquidGlassTheme.pillFill(colorScheme), in: Capsule())
            Text("Apple 网络质量测试")
                .font(.system(size: 24, weight: .bold))
            Text("测试当前网络的吞吐速度与高负载交互响应能力（RPM）")
                .font(.callout)
                .foregroundStyle(.secondary)
        }
    }

    private var resultCards: some View {
        HStack(spacing: 14) {
            resultCard(
                title: "响应能力",
                value: formatted(model.result?.responsivenessRPM),
                unit: "RPM",
                color: LiquidGlassTheme.chartViolet
            )
            resultCard(
                title: "下载速度",
                value: formatted(model.result?.downloadMegabitsPerSecond),
                unit: "Mbps",
                color: LiquidGlassTheme.chartSky
            )
            resultCard(
                title: "上传速度",
                value: formatted(model.result?.uploadMegabitsPerSecond),
                unit: "Mbps",
                color: LiquidGlassTheme.chartEmerald
            )
        }
    }

    private func resultCard(
        title: String,
        value: String,
        unit: String,
        color: Color
    ) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(color)
            GlassCounterText(
                text: value,
                font: .system(size: 36, weight: .bold)
            )
            Text(unit)
                .font(.system(size: 11))
                .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity)
        .liquidGlassCard(cornerRadius: 20)
        .shadow(
            color: model.isRunning ? color.opacity(pulse ? 0.24 : 0.04) : .clear,
            radius: pulse ? 18 : 6
        )
    }

    private var statusCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text(statusText)
                    .font(.callout.weight(.semibold))
                Spacer()
                if model.isRunning {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            Divider().opacity(0.4)
            HStack(spacing: 12) {
                let result = model.result
                detail("空闲延迟", result.map { String(format: "%.1f ms", $0.idleLatencyMilliseconds) } ?? "—")
                detail("流量消耗", result.map { formattedBytes($0.totalBytesTransferred) } ?? "—")
                    .help(result.map { "下载 \(formattedBytes($0.downloadBytesTransferred)) · 上传 \(formattedBytes($0.uploadBytesTransferred))" } ?? "")
                detail("网络接口", result?.interfaceName ?? "—")
                detail("测试节点", result?.testEndpoint ?? "—")
                    .help(result?.testEndpoint ?? "")
            }

            if let errorMessage = model.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassCard(cornerRadius: 18)
    }

    private func detail(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text(title)
                .font(.caption2)
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var controls: some View {
        HStack(spacing: 12) {
            HStack(spacing: 8) {
                Text("持续时长")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Button("−") {
                    testDurationSeconds = max(NetworkSpeedTestService.testDurationRange.lowerBound, testDurationSeconds - 5)
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 9, verticalPadding: 4))
                .disabled(model.isRunning || testDurationSeconds <= NetworkSpeedTestService.testDurationRange.lowerBound)

                Text("\(testDurationSeconds) 秒")
                    .font(.system(size: 12, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .frame(width: 44)

                Button("+") {
                    testDurationSeconds = min(NetworkSpeedTestService.testDurationRange.upperBound, testDurationSeconds + 5)
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 9, verticalPadding: 4))
                .disabled(model.isRunning || testDurationSeconds >= NetworkSpeedTestService.testDurationRange.upperBound)
            }

            Spacer()

            if model.isRunning {
                Button("取消", action: model.cancel)
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 16, verticalPadding: 8))
            }
            Button(primaryButtonTitle) {
                model.start(durationSeconds: testDurationSeconds)
            }
            .buttonStyle(LiquidGlassButtonStyle(variant: .obsidianPrimary, horizontalPadding: 24, verticalPadding: 10))
            .help("显示多轮平均值与累计流量，RPM 越高表示交互响应越好，结果不会保存。")
            .keyboardShortcut(.return, modifiers: [.command])
            .disabled(model.isRunning)
        }
    }

    private var statusText: String {
        switch model.phase {
        case .idle:
            return model.result == nil ? "准备开始测速" : "显示上次测试结果"
        case .testing:
            return model.result == nil
                ? "正在运行 Apple 网络质量测试…"
                : "正在运行新测试，上次结果暂时保留"
        case .completed:
            return "测速完成"
        case .failed:
            return "测速失败，请检查网络后重试"
        }
    }

    private var primaryButtonTitle: String {
        switch model.phase {
        case .idle:
            return "开始测速"
        case .completed, .failed:
            return "重新测速"
        case .testing:
            return "测速中…"
        }
    }

    private func formatted(_ value: Double?) -> String {
        guard let value else { return "—" }
        if value >= 100 {
            return String(format: "%.0f", value)
        }
        return String(format: "%.1f", value)
    }

    private func formattedBytes(_ bytes: Int64) -> String {
        Self.byteFormatter.string(fromByteCount: bytes)
    }

    private static let byteFormatter: ByteCountFormatter = {
        let formatter = ByteCountFormatter()
        formatter.allowedUnits = [.useKB, .useMB, .useGB]
        formatter.countStyle = .file
        return formatter
    }()
}
