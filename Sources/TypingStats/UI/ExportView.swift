import SwiftUI
import AppKit
import UniformTypeIdentifiers

struct ExportView: View {
    @State private var message: String?

    private let exporter = StatsExporter()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 6) {
                Label("导出全部历史统计", systemImage: "square.and.arrow.up")
                    .font(.subheadline.weight(.semibold))
                Text("包含每日日期、当日按键数、估算字数与当日 Top 应用记录，可用于本地备份或数据分析。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .liquidGlassWell(cornerRadius: 13)

            HStack(spacing: 10) {
                Button("导出 CSV…") { export(.csv) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .obsidianPrimary))
                Button("导出 JSON…") { export(.json) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear))
            }

            if let message {
                Text(message)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .liquidGlassWell(cornerRadius: 10)
            }
            Spacer(minLength: 0)
        }
        .padding(16)
    }

    private enum Format { case csv, json }

    private func export(_ format: Format) {
        let panel = NSSavePanel()
        switch format {
        case .csv:
            panel.allowedContentTypes = [.commaSeparatedText]
            panel.nameFieldStringValue = "TypingStats.csv"
        case .json:
            panel.allowedContentTypes = [.json]
            panel.nameFieldStringValue = "TypingStats.json"
        }

        guard panel.runModal() == .OK, let url = panel.url else { return }
        do {
            let content = try format == .csv ? exporter.csv() : exporter.json()
            try content.write(to: url, atomically: true, encoding: .utf8)
            message = "已导出到 \(url.path)"
        } catch {
            message = "导出失败:\(error.localizedDescription)"
        }
    }
}
