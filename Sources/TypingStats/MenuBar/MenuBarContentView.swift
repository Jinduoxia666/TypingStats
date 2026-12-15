import SwiftUI
import AppKit

/// Tiny dedicated model for the always-visible menu-bar label. The label must
/// NOT observe AppState directly: AppState publishes on every keystroke (plus
/// hardware/sync ticks), and re-rendering the MenuBarExtra label that often
/// costs CPU and slowly grows memory. This model publishes only when the
/// rendered text actually changes.
@MainActor
final class MenuBarLabelModel: ObservableObject {
    @Published private(set) var text: String = "0"
    @Published private(set) var showsWarning: Bool = true

    func update(text: String, showsWarning: Bool) {
        if self.text != text { self.text = text }
        if self.showsWarning != showsWarning { self.showsWarning = showsWarning }
    }

    /// Keeps the always-visible menu-bar number short: at most 3 digits, using
    /// k/m/b suffixes above 999 (e.g. 999 → "999", 1200 → "1.2k", 45000 → "45k").
    nonisolated static func compact(_ n: Int) -> String {
        if n < 1000 { return "\(n)" }
        var value = Double(n)
        var unit = ""
        for u in ["k", "m", "b"] {
            value /= 1000
            unit = u
            if value < 1000 { break }
        }
        return value < 10
            ? String(format: "%.1f%@", value, unit)
            : String(format: "%.0f%@", value, unit)
    }
}

struct MenuBarLabel: View {
    @EnvironmentObject private var model: MenuBarLabelModel

    var body: some View {
        if model.showsWarning {
            Image(systemName: "exclamationmark.triangle.fill")
        } else {
            Text(model.text)
                .monospacedDigit()
        }
    }
}

struct MenuBarContentView: View {
    var dismissMenu: () -> Void
    var showMainWindow: () -> Void

    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var hardware: HardwareStatsModel
    @EnvironmentObject private var fixedInputSource: FixedInputSourceController

    var body: some View {
        VStack(alignment: .leading, spacing: 11) {
            if state.permissionStatus != .granted {
                permissionPrompt
            } else {
                heroStatsCard
                hardwareCapsule
            }

            fixedInputSourceControls

            HStack(spacing: 8) {
                Button {
                    dismissMenu()
                    DispatchQueue.main.async {
                        state.calculatorWindowController.show()
                    }
                } label: {
                    Text("桌面计算器")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 10, verticalPadding: 8, cornerRadius: 13))

                Button {
                    dismissMenu()
                    DispatchQueue.main.async {
                        state.showTimestampFromMenuBar()
                    }
                } label: {
                    Text("时间戳转换")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 10, verticalPadding: 8, cornerRadius: 13))
            }

            actions

            Text(versionText)
                .font(.system(size: 10, design: .monospaced))
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
                .textSelection(.enabled)
        }
        .padding(14)
        .frame(width: 296)
        .liquidGlassCard(cornerRadius: 22, elevated: true)
    }

    private var heroStatsCard: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text("今日字数")
                    .font(.system(size: 11.5, weight: .medium))
                    .foregroundStyle(.secondary)
                Spacer()
                Text("监听中")
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(LiquidGlassTheme.chartEmerald)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2.5)
                    .background(LiquidGlassTheme.chartEmerald.opacity(0.14), in: Capsule())
            }

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                GlassCounterText(
                    text: estimatedChars.formatted(),
                    font: .system(size: 34, weight: .bold, design: .rounded)
                )
                Text("字")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                Spacer()
            }

            HStack(spacing: 6) {
                Text("本机 \(localChars.formatted()) 字")
                if state.otherDevicesTodayKeystrokes > 0 {
                    Text("·")
                    Text("其他设备 \(otherDevicesChars.formatted()) 字")
                }
            }
            .font(.system(size: 11))
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassWell(cornerRadius: 15)
    }

    private var hardwareCapsule: some View {
        HStack(spacing: 0) {
            telemetryCell(title: hardwareLabelText, value: hardwareValueText)
            Divider().frame(height: 24).opacity(0.4)
            telemetryCell(title: "应用内存", value: appMemoryText)
            Divider().frame(height: 24).opacity(0.4)
            telemetryCell(title: "系统内存", value: systemMemoryText)
        }
        .padding(.vertical, 9)
        .padding(.horizontal, 6)
        .liquidGlassWell(cornerRadius: 14)
    }

    private func telemetryCell(title: String, value: String) -> some View {
        VStack(spacing: 3) {
            Text(title)
                .font(.system(size: 10))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            Text(value)
                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity)
    }

    private var fixedInputSourceControls: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("固定输入法")
                    .font(.system(size: 12, weight: .medium))
                Spacer()
                Toggle("固定输入法", isOn: $fixedInputSource.isEnabled)
                    .labelsHidden()
                    .toggleStyle(LiquidGlassToggleStyle())
            }

            Menu {
                ForEach(fixedInputSource.availableInputSources) { inputSource in
                    Button {
                        fixedInputSource.selectedInputSourceID = inputSource.id
                    } label: {
                        if inputSource.id == fixedInputSource.selectedInputSourceID {
                            Label(inputSource.name, systemImage: "checkmark")
                        } else {
                            Text(inputSource.name)
                        }
                    }
                }
            } label: {
                HStack(spacing: 6) {
                    Text(selectedInputSourceName)
                        .font(.system(size: 12))
                        .lineLimit(1)
                        .truncationMode(.tail)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    Image(systemName: "chevron.down")
                        .font(.system(size: 9, weight: .semibold))
                        .foregroundStyle(.secondary)
                        .accessibilityHidden(true)
                }
                .padding(.horizontal, 10)
                .frame(height: 28)
                .liquidGlassWell(cornerRadius: 10)
            }
            .menuStyle(.button)
            .buttonStyle(.plain)
            .menuIndicator(.hidden)
            .accessibilityLabel("输入法")
            .accessibilityValue(selectedInputSourceName)
            .help(selectedInputSourceName)
            .disabled(fixedInputSource.availableInputSources.isEmpty)
        }
        .padding(12)
        .liquidGlassWell(cornerRadius: 14)
    }

    private var selectedInputSourceName: String {
        fixedInputSource.availableInputSources.first {
            $0.id == fixedInputSource.selectedInputSourceID
        }?.name ?? "暂无可用输入法"
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "—"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "—"
        return "版本 \(version) · \(build)"
    }

    private var estimatedChars: Int {
        CharEstimate.characters(fromKeystrokes: state.todayKeystrokesMerged, factor: state.keystrokesPerCharacter)
    }

    private var localChars: Int {
        CharEstimate.characters(fromKeystrokes: state.todayKeystrokes, factor: state.keystrokesPerCharacter)
    }

    private var otherDevicesChars: Int {
        CharEstimate.characters(fromKeystrokes: state.otherDevicesTodayKeystrokes, factor: state.keystrokesPerCharacter)
    }

    private var hardwareLabelText: String {
        hardware.snapshot.cpuTemperatureCelsius == nil ? "热状态" : "CPU 温度"
    }

    private var hardwareValueText: String {
        if let value = hardware.snapshot.cpuTemperatureCelsius {
            return "\(Int(value.rounded()))°C"
        }

        switch hardware.snapshot.systemThermalState {
        case .nominal: return "正常"
        case .fair: return "轻微"
        case .serious: return "严重"
        case .critical: return "危险"
        @unknown default: return "未知"
        }
    }

    private var appMemoryText: String {
        guard let memoryStats = hardware.snapshot.memoryStats else { return "—" }
        return formatBytes(memoryStats.appResidentBytes)
    }

    private var systemMemoryText: String {
        guard let memoryStats = hardware.snapshot.memoryStats else { return "—" }
        return "\(formatBytes(memoryStats.systemUsedBytes))/\(formatBytes(memoryStats.systemTotalBytes))"
    }

    private func formatBytes(_ bytes: UInt64) -> String {
        let value = Double(bytes)
        let gb = value / 1_073_741_824
        if gb >= 1 {
            return String(format: "%.1fG", gb)
        }
        return "\(Int((value / 1_048_576).rounded()))M"
    }

    private var permissionPrompt: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("需要辅助功能权限才能开始计数")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Button("授予权限") {
                state.requestAccessibilityPermission()
            }
            .buttonStyle(LiquidGlassButtonStyle(variant: .obsidianPrimary, horizontalPadding: 14, verticalPadding: 7))
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .liquidGlassWell(cornerRadius: 14)
    }

    private var actions: some View {
        HStack(spacing: 8) {
            Button {
                openMainWindow()
            } label: {
                Text("打开主窗口")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(LiquidGlassButtonStyle(variant: .obsidianPrimary, horizontalPadding: 14, verticalPadding: 8))

            Button("退出") {
                NSApplication.shared.terminate(nil)
            }
            .buttonStyle(LiquidGlassButtonStyle(variant: .danger, horizontalPadding: 14, verticalPadding: 8))
            .keyboardShortcut("q")
        }
    }

    private func openMainWindow() {
        dismissMenu()
        state.prepareToOpenMainWindow()
        NSApp.setActivationPolicy(.regular)
        showMainWindow()
        DispatchQueue.main.async {
            state.prepareToOpenMainWindow()
            NSApp.activate(ignoringOtherApps: true)
            NSApp.windows.first { $0.canBecomeMain }?.makeKeyAndOrderFront(nil)
        }
    }
}
