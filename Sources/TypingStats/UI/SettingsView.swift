import AppKit
import SwiftUI

struct SettingsView: View {
    private enum SettingsTab: String, CaseIterable {
        case general = "通用"
        case apps = "排除应用"
        case sync = "iCloud 同步"
        case export = "数据导出"
    }

    @EnvironmentObject private var state: AppState
    @EnvironmentObject private var fixedInputSource: FixedInputSourceController
    @State private var selectedTab: SettingsTab = .general

    private var tabItems: [LiquidGlassTabItem<SettingsTab>] {
        SettingsTab.allCases.map { LiquidGlassTabItem(id: $0, title: $0.rawValue) }
    }

    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let windowShape = RoundedRectangle(cornerRadius: 26, style: .continuous)
        ZStack {
            FluidWallpaperBackground()

            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("TypingStats 设置")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(.primary.opacity(0.88))
                    Spacer()
                }
                .padding(.leading, 66)
                .padding(.top, 4)
                .frame(height: 26)

                LiquidGlassTabs(items: tabItems, selection: $selectedTab, expands: true)

                Group {
                    switch selectedTab {
                    case .general:
                        general
                    case .apps:
                        ExcludedAppsView()
                    case .sync:
                        SyncView()
                    case .export:
                        ExportView()
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .liquidGlassCard(cornerRadius: 20)
            }
            .padding(.horizontal, 20)
            .padding(.top, 20)
            .padding(.bottom, 20)
        }
        .clipShape(windowShape)
        .overlay {
            windowShape
                .strokeBorder(LiquidGlassTheme.cardBorder(colorScheme), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background(TransparentTitleBarAccessor(cornerRadius: 26))
        .frame(width: 520, height: 460)
    }

    private var general: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("平均每字按键数")
                        .font(.subheadline.weight(.semibold))
                    Text("中文拼音建议 2.0–3.0，纯英文设 1.0")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                HStack(spacing: 8) {
                    Button("−") {
                        state.keystrokesPerCharacter = max(1.0, state.keystrokesPerCharacter - 0.5)
                    }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 9, verticalPadding: 4))
                    .disabled(state.keystrokesPerCharacter <= 1.0)

                    Text(String(format: "%.1f", state.keystrokesPerCharacter))
                        .font(.system(size: 13, weight: .semibold, design: .monospaced))
                        .monospacedDigit()
                        .frame(width: 30)

                    Button("+") {
                        state.keystrokesPerCharacter = min(6.0, state.keystrokesPerCharacter + 0.5)
                    }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 9, verticalPadding: 4))
                    .disabled(state.keystrokesPerCharacter >= 6.0)
                }
            }
            .padding(12)
            .liquidGlassWell(cornerRadius: 13)

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("固定输入法")
                        .font(.subheadline.weight(.medium))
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
                            .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9, weight: .semibold))
                            .foregroundStyle(.secondary)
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
                .disabled(fixedInputSource.availableInputSources.isEmpty)
            }
            .padding(12)
            .liquidGlassWell(cornerRadius: 13)

            VStack(spacing: 8) {
                HStack {
                    Text("剪贴板历史快捷键")
                        .font(.subheadline)
                    Spacer()
                    ShortcutRecorderButton(
                        shortcut: $state.clipboardShortcut,
                        onRecordingChanged: state.setShortcutRecording
                    )
                }
                Divider().opacity(0.35)
                HStack {
                    Text("时间戳转换快捷键")
                        .font(.subheadline)
                    Spacer()
                    ShortcutRecorderButton(
                        shortcut: $state.timestampShortcut,
                        onRecordingChanged: state.setShortcutRecording
                    )
                }
            }
            .padding(12)
            .liquidGlassWell(cornerRadius: 13)

            Text("统计完全在本地进行，不上传任何内容。只统计 a–z、A–Z、0–9。")
                .font(.caption)
                .foregroundStyle(.secondary)

            Spacer(minLength: 0)

            Text(versionText)
                .font(.caption2)
                .monospacedDigit()
                .foregroundStyle(.secondary)
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private var selectedInputSourceName: String {
        fixedInputSource.availableInputSources.first {
            $0.id == fixedInputSource.selectedInputSourceID
        }?.name ?? "暂无可用输入法"
    }

    private var versionText: String {
        let version = Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "-"
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "-"
        return "版本 \(version) (\(build))"
    }
}

private struct ShortcutRecorderButton: View {
    @Binding var shortcut: ClipboardShortcut
    let onRecordingChanged: (Bool) -> Void
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        Button(isRecording ? "按下快捷键..." : shortcut.displayText) {
            toggleRecording()
        }
        .buttonStyle(LiquidGlassButtonStyle(
            variant: isRecording ? .obsidianPrimary : .clear,
            horizontalPadding: 12,
            verticalPadding: 5
        ))
        .onDisappear {
            stopRecording()
        }
    }

    private func toggleRecording() {
        isRecording ? stopRecording() : startRecording()
    }

    private func startRecording() {
        stopRecording()
        isRecording = true
        onRecordingChanged(true)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            let newShortcut = ClipboardShortcut(event: event)
            guard newShortcut.isUsable else { return nil }
            shortcut = newShortcut
            stopRecording()
            return nil
        }
    }

    private func stopRecording() {
        if let monitor {
            NSEvent.removeMonitor(monitor)
        }
        monitor = nil
        isRecording = false
        onRecordingChanged(false)
    }
}
