import SwiftUI
import AppKit

struct ExcludedAppsView: View {
    @EnvironmentObject private var state: AppState
    @State private var apps: [AppEntry] = []

    struct AppEntry: Identifiable {
        let id: String   // bundle id
        let name: String
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Text("被排除的 app 不会统计其输入（例如密码管理器、游戏）。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                if !state.excludedBundleIds.isEmpty {
                    Text("已排除 \(state.excludedBundleIds.count)")
                        .font(.caption2.weight(.medium))
                        .foregroundStyle(.secondary)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .liquidGlassWell(cornerRadius: 99)
                }
            }

            ScrollView {
                LazyVStack(spacing: 6) {
                    ForEach(apps) { app in
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text(app.name)
                                    .font(.system(size: 13, weight: .medium))
                                    .lineLimit(1)
                                Text(app.id)
                                    .font(.system(size: 10, design: .monospaced))
                                    .foregroundStyle(.secondary)
                                    .lineLimit(1)
                            }
                            Spacer(minLength: 8)
                            Toggle("", isOn: binding(for: app.id))
                                .labelsHidden()
                                .toggleStyle(LiquidGlassToggleStyle())
                                .accessibilityLabel("排除 \(app.name)")
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .liquidGlassWell(cornerRadius: 11)
                    }
                }
                .padding(.vertical, 2)
            }
        }
        .padding(16)
        .onAppear(perform: reload)
    }

    private func binding(for bundleId: String) -> Binding<Bool> {
        Binding(
            get: { state.excludedBundleIds.contains(bundleId) },
            set: { state.setExcluded(bundleId, excluded: $0) }
        )
    }

    /// Merge apps that have recorded stats, currently-running apps, and any
    /// already-excluded ids — so anything worth excluding shows up.
    private func reload() {
        var merged: [String: String] = [:]

        for app in MergedStats().knownApps() {
            merged[app.bundleId] = app.name
        }
        for app in NSWorkspace.shared.runningApplications
        where app.activationPolicy == .regular {
            if let id = app.bundleIdentifier {
                merged[id] = app.localizedName ?? id
            }
        }
        for id in state.excludedBundleIds where merged[id] == nil {
            merged[id] = id
        }

        apps = merged
            .map { AppEntry(id: $0.key, name: $0.value) }
            .sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}
