import SwiftUI

struct SyncView: View {
    @EnvironmentObject private var state: AppState

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if state.syncAvailable {
                VStack(alignment: .leading, spacing: 6) {
                    Label("iCloud 同步已启用", systemImage: "checkmark.icloud.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(LiquidGlassTheme.chartEmerald)
                    Text("每台 Mac 把统计写入 iCloud Drive 的 TypingStats 文件夹并互相合并求和。同步有几秒到几分钟延迟，不是实时。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .liquidGlassWell(cornerRadius: 13)

                deviceList

                Spacer(minLength: 0)

                HStack {
                    Spacer()
                    Button("立即同步") { state.syncNow() }
                        .buttonStyle(LiquidGlassButtonStyle(variant: .obsidianPrimary))
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Label("iCloud 同步不可用", systemImage: "xmark.icloud")
                        .font(.subheadline.weight(.semibold))
                    Text("请在「系统设置 → Apple ID → iCloud → iCloud 云盘」中开启 iCloud Drive，然后重启 TypingStats。开启前数据只保存在本机。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .padding(12)
                .frame(maxWidth: .infinity, alignment: .leading)
                .liquidGlassWell(cornerRadius: 13)
                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
    }

    private var deviceList: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("已同步的设备")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)

            ScrollView {
                VStack(spacing: 6) {
                    ForEach(state.syncedDevices) { device in
                        HStack(spacing: 10) {
                            Image(systemName: device.isSelf ? "desktopcomputer" : "laptopcomputer")
                                .font(.system(size: 13))
                                .foregroundStyle(device.isSelf ? LiquidGlassTheme.chartSky : LiquidGlassTheme.chartViolet)
                                .frame(width: 22)
                            VStack(alignment: .leading, spacing: 1) {
                                Text(device.name + (device.isSelf ? "（本机）" : ""))
                                    .font(.system(size: 13, weight: .medium))
                                let words = CharEstimate.characters(
                                    fromKeystrokes: device.todayKeystrokes,
                                    factor: state.keystrokesPerCharacter
                                )
                                Text("今日 \(words.formatted()) 字 · 更新于 \(device.updatedAt.formatted(date: .omitted, time: .shortened))")
                                    .font(.caption2)
                                    .monospacedDigit()
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .liquidGlassWell(cornerRadius: 11)
                    }
                }
            }

            if state.syncedDevices.count <= 1 {
                Text("还没检测到其他设备。在另一台 Mac 上安装并登录同一 iCloud 账号即可自动出现。")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
    }
}
