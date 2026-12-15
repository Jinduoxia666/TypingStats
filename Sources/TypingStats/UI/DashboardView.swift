import SwiftUI

struct DashboardView: View {
    private enum Tab: Int, CaseIterable {
        case today = 1, launchd, clipboard, history, apps, network

        var title: String {
            switch self {
            case .today: return "今日"
            case .launchd: return "定时任务"
            case .clipboard: return "剪贴板"
            case .history: return "历史"
            case .apps: return "应用"
            case .network: return "测速"
            }
        }

        var pageTitle: String {
            switch self {
            case .today: return "今日看板"
            case .launchd: return "定时任务"
            case .clipboard: return "剪贴板历史"
            case .history: return "历史趋势"
            case .apps: return "应用排行"
            case .network: return "网络测速"
            }
        }

        var symbol: String {
            switch self {
            case .today: return "chart.bar"
            case .launchd: return "clock"
            case .clipboard: return "clipboard"
            case .history: return "chart.line.uptrend.xyaxis"
            case .apps: return "square.grid.2x2"
            case .network: return "speedometer"
            }
        }

        var shortcut: KeyEquivalent {
            switch self {
            case .today: return "1"
            case .launchd: return "2"
            case .clipboard: return "3"
            case .history: return "4"
            case .apps: return "5"
            case .network: return "6"
            }
        }
    }

    @Environment(\.colorScheme) private var colorScheme
    @State private var selection: Tab = .today
    @State private var loadedTabs: Set<Tab> = [.today]

    private var dockItems: [LiquidGlassTabItem<Tab>] {
        Tab.allCases.map {
            LiquidGlassTabItem(
                id: $0,
                title: $0.title,
                systemImage: $0.symbol,
                help: "\($0.title)（⌘\($0.rawValue)）"
            )
        }
    }

    var body: some View {
        let windowShape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        ZStack(alignment: .bottom) {
            FluidWallpaperBackground()

            VStack(spacing: 0) {
                topChromeBar

                ZStack {
                    tab(.today) { TodayDashboardView(isActive: selection == .today) }
                    tab(.launchd) { LaunchdView(isActive: selection == .launchd) }
                    tab(.clipboard) { ClipboardHistoryView(isActive: selection == .clipboard) }
                    tab(.history) { HistoryChartView(isActive: selection == .history) }
                    tab(.apps) { TopAppView(isActive: selection == .apps) }
                    tab(.network) { NetworkSpeedTestView(isActive: selection == .network) }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 72)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }

            LiquidGlassTabs(items: dockItems, selection: $selection, dockStyle: true)
                .padding(.horizontal, 20)
                .padding(.bottom, 14)
        }
        .clipShape(windowShape)
        .overlay {
            windowShape
                .strokeBorder(LiquidGlassTheme.cardBorder(colorScheme), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .ignoresSafeArea(.container, edges: .top)
        .background {
            // Preserve ⌘1–⌘6 global tab switching shortcuts
            ForEach(Tab.allCases, id: \.self) { item in
                Button(item.title) { selection = item }
                    .keyboardShortcut(item.shortcut, modifiers: .command)
                    .opacity(0)
                    .frame(width: 0, height: 0)
                    .accessibilityHidden(true)
            }
        }
        .onChange(of: selection) { loadedTabs.insert($0) }
    }

    private var topChromeBar: some View {
        HStack(spacing: 8) {
            Text(selection.pageTitle)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(.secondary)

            Spacer()

            if #available(macOS 14.0, *) {
                SettingsLink {
                    Image(systemName: "gearshape")
                        .font(.system(size: 13, weight: .medium))
                        .frame(width: 16, height: 16)
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 8, verticalPadding: 8))
                .help("设置 (⌘,)")
            }
        }
        .padding(.leading, 92)
        .padding(.trailing, 20)
        .padding(.top, 16)
        .padding(.bottom, 8)
        .frame(height: 56)
    }

    @ViewBuilder
    private func tab<Content: View>(_ tab: Tab, @ViewBuilder content: () -> Content) -> some View {
        // Preserve page state after the first visit, but let inactive pages
        // release their expensive UI and stop view-only refresh subscriptions.
        if selection == tab || loadedTabs.contains(tab) {
            content()
                .allowsHitTesting(selection == tab)
                .accessibilityHidden(selection != tab)
        }
    }
}
