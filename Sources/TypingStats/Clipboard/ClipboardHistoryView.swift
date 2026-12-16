import AppKit
import SwiftUI

struct ClipboardHistoryView: View {
    var isActive: Bool = true

    @EnvironmentObject private var model: ClipboardViewModel
    @State private var filter: ClipboardFilter = .all
    @State private var searchText = ""
    @State private var selectedID: ClipboardHistoryItem.ID?
    @Namespace private var rowSelectionNamespace

    private var filterItems: [LiquidGlassTabItem<ClipboardFilter>] {
        ClipboardFilter.allCases.map { LiquidGlassTabItem(id: $0, title: $0.rawValue) }
    }

    private var filteredItems: [ClipboardHistoryItem] {
        filter.apply(to: model.items, search: searchText)
    }

    var body: some View {
        if isActive {
            content
        } else {
            Color.clear
        }
    }

    private var content: some View {
        let results = filteredItems
        let selectedItem = results.first { $0.id == selectedID } ?? results.first
        return HStack(spacing: 14) {
            // Left list glass card
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("剪贴板历史")
                            .font(.system(size: 14, weight: .semibold))
                        Text("按 \(model.shortcut.displayText) 随时呼出悬浮快选")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Button("清空") {
                        model.clear()
                    }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .danger, horizontalPadding: 11, verticalPadding: 5))
                    .disabled(model.items.isEmpty)
                }

                HStack(spacing: 6) {
                    Image(systemName: "magnifyingglass")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                    TextField("搜索文字、代码…", text: $searchText)
                        .textFieldStyle(.plain)
                        .font(.system(size: 12))
                }
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .liquidGlassWell(cornerRadius: 11)

                LiquidGlassTabs(items: filterItems, selection: $filter, compact: true, expands: true)

                if results.isEmpty {
                    VStack(spacing: 8) {
                        Image(systemName: "clipboard")
                            .font(.system(size: 28))
                            .foregroundStyle(.secondary)
                        Text("暂无匹配的剪贴板历史")
                            .font(.callout.weight(.medium))
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    ScrollView {
                        LazyVStack(spacing: 3) {
                            ForEach(Array(results.enumerated()), id: \.element.id) { index, item in
                                mainListRow(index: index + 1, item: item, isSelected: selectedItem?.id == item.id)
                            }
                        }
                        .padding(.vertical, 2)
                    }
                }
            }
            .padding(12)
            .frame(width: 350)
            .liquidGlassCard(cornerRadius: 20)

            // Right live detail glass card
            detailPane(selectedItem)
                .padding(20)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .liquidGlassCard(cornerRadius: 20)
        }
        .padding(.top, 2)
    }

    private func mainListRow(index: Int, item: ClipboardHistoryItem, isSelected: Bool) -> some View {
        return Button {
            withAnimation(.spring(response: 0.28, dampingFraction: 0.78)) {
                selectedID = item.id
            }
        } label: {
            HStack(spacing: 10) {
                Text("\(index)")
                    .font(.system(size: 11, weight: .medium, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
                    .frame(width: 18, alignment: .trailing)

                if item.kind == .image, let data = item.thumbnailJPEGData {
                    ClipboardRowThumbnail(data: data)
                        .frame(width: 28, height: 22)
                        .clipShape(RoundedRectangle(cornerRadius: 5))
                }

                Text(item.kind == .text ? item.previewTitle : "图片")
                    .font(.system(size: 12, weight: isSelected ? .semibold : .regular))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if item.pinned == true {
                    Image(systemName: "star.fill").foregroundStyle(.orange)
                }
            }
            .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.8))
            .padding(.leading, 14)
            .padding(.trailing, 10)
            .padding(.vertical, 9)
            .background {
                if isSelected {
                    FrostedGraphitePill(cornerRadius: 12)
                        .matchedGeometryEffect(id: "mainClipSelection", in: rowSelectionNamespace)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private func detailPane(_ selectedItem: ClipboardHistoryItem?) -> some View {
        if let item = selectedItem {
            ClipboardDetail(item: item, quick: false)
        } else {
            VStack(spacing: 8) {
                Image(systemName: "clipboard")
                    .font(.system(size: 32))
                    .foregroundStyle(.secondary)
                Text("复制文字或图片后会自动出现在这里")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }
}

private struct ClipboardDetail: View {
    @EnvironmentObject private var model: ClipboardViewModel
    let item: ClipboardHistoryItem
    let quick: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text(item.kind == .image ? "剪贴板图片" : item.isCode ? "代码片段" : "纯文本")
                    .font(.caption.weight(.semibold))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 4)
                    .background(Color.primary.opacity(0.07), in: Capsule())
                Spacer()
                Text(Self.dateFormatter.string(from: item.createdAt))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Group {
                switch item.kind {
                case .text:
                    ScrollView {
                        Text(item.text ?? item.previewTitle)
                            .font(.system(size: 13, design: item.isCode ? .monospaced : .default))
                            .textSelection(.enabled)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(14)
                    }
                case .image:
                    if let data = item.thumbnailJPEGData, let image = NSImage(data: data) {
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFit()
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                            .padding(12)
                    } else {
                        VStack(spacing: 8) {
                            Image(systemName: "photo")
                                .font(.system(size: 32))
                                .foregroundStyle(.secondary)
                            Text("图片不可预览")
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .liquidGlassWell(cornerRadius: 14)

            HStack {
                if !quick, let text = item.text {
                    Text("\(text.count) 个字符 · \(text.utf8.reduce(1) { $1 == 10 ? $0 + 1 : $0 }) 行")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 0)
                Button(item.pinned == true ? "取消固定" : "固定") { model.togglePin(item) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear))
                Button(quick ? "复制" : "复制到剪贴板") { model.copy(item) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: quick ? .clear : .obsidianPrimary))
                Button("粘贴 ↵") { model.paste(item) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: quick ? .obsidianPrimary : .clear))
            }
        }
    }

    private static let dateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "zh_CN")
        formatter.dateFormat = "M月d日 HH:mm"
        return formatter
    }()
}

// MARK: - Floating Clipboard Quick Picker (Frosted Graphite Sliding Pill)

struct ClipboardQuickPickerView: View {
    @EnvironmentObject private var model: ClipboardViewModel
    let close: () -> Void
    @State private var windowPinned = false
    let setPinned: (Bool) -> Void
    let searchFocusChanged: (Bool) -> Void
    @FocusState private var searching: Bool
    @Namespace private var quickSelectionNamespace

    var body: some View {
        GeometryReader { geometry in
            HStack(alignment: .top, spacing: ClipboardPickerConfig.spacing) {
                VStack(spacing: 10) {
                    HStack(spacing: 8) {
                        TextField("搜索剪贴板历史…", text: $model.quickSearch)
                            .textFieldStyle(.plain)
                            .focused($searching)
                            .font(.system(size: 12))
                            .padding(.horizontal, 14)
                            .frame(height: 32)
                            .liquidGlassWell(cornerRadius: 13)
                        Button {
                            windowPinned.toggle()
                            setPinned(windowPinned)
                        } label: {
                            Image(systemName: windowPinned ? "pin.fill" : "pin").frame(width: 16, height: 16)
                        }
                        .buttonStyle(LiquidGlassButtonStyle(variant: windowPinned ? .obsidianPrimary : .clear,
                                                            horizontalPadding: 8, verticalPadding: 8))
                        .help(windowPinned ? "取消固定窗口" : "固定窗口")
                        .accessibilityLabel(windowPinned ? "取消固定窗口" : "固定窗口")
                        Button(action: close) { Image(systemName: "xmark").frame(width: 16, height: 16) }
                            .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 8, verticalPadding: 8))
                            .accessibilityLabel("关闭")
                    }
                    HStack {
                        LiquidGlassTabs(items: ClipboardFilter.allCases.map {
                            LiquidGlassTabItem(id: $0, title: $0.rawValue)
                        }, selection: $model.quickFilter, compact: true)
                        Spacer()
                        Text("\(model.quickItems.count) 项").monospacedDigit()
                    }
                    if model.quickItems.isEmpty {
                        Text("暂无匹配的剪贴板历史")
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else {
                        list
                    }
                    Divider()
                    Text(searching ? "↑↓ 选择 · ↵ 粘贴 · Esc 关闭" : "↑↓ 选择 · ↵ 粘贴 · 1–8 快捷粘贴 · P 固定 · Esc 关闭")
                        .foregroundStyle(.secondary)
                }
                .font(.system(size: 11))
                .padding(14)
                .frame(width: ClipboardPickerConfig.width, height: geometry.size.height)
                .liquidGlassCard(cornerRadius: 24, elevated: true)

                if geometry.size.width >= ClipboardPickerConfig.expandedWidth,
                   model.quickItems.indices.contains(model.selectionIndex) {
                    ClipboardDetail(item: model.quickItems[model.selectionIndex], quick: true)
                        .padding(16)
                        .frame(width: ClipboardPickerConfig.previewWidth, height: min(geometry.size.height, ClipboardPickerConfig.previewHeight))
                        .liquidGlassCard(cornerRadius: 24, elevated: true)
                }
            }
        }
        .onAppear { searching = false }
        .onChange(of: searching) { _, focused in searchFocusChanged(focused) }
    }

    private var list: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 3) {
                    ForEach(Array(model.quickItems.enumerated()), id: \.element.id) { index, item in
                        QuickPickerCell(
                            index: index + 1, item: item,
                            isSelected: model.selectionIndex == index,
                            selectionNamespace: quickSelectionNamespace,
                            onSelect: { model.paste(item) }
                        )
                        .id(index)
                        .onContinuousHover { phase in
                            if case .active = phase { model.select(at: index) }
                        }
                    }
                }
            }
            .onChange(of: model.selectionIndex) { _, index in proxy.scrollTo(index) }
            .onChange(of: model.quickItems.map(\.id)) { _, _ in proxy.scrollTo(model.selectionIndex) }
        }
    }
}

private struct QuickPickerCell: View {
    let index: Int
    let item: ClipboardHistoryItem
    let isSelected: Bool
    let selectionNamespace: Namespace.ID
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Text("\(index)")
                    .font(.system(size: 13, weight: .semibold, design: .monospaced))
                    .monospacedDigit()
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)
                    .frame(width: 22, alignment: .trailing)

                itemPreview

                Text(title)
                    .font(.system(size: 12, weight: isSelected ? .semibold : .medium))
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if item.pinned == true { Image(systemName: "star.fill").foregroundStyle(.orange) }
            }
            .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.82))
            .padding(.leading, 14)
            .padding(.trailing, 12)
            .frame(height: ClipboardPickerConfig.rowHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isSelected {
                    FrostedGraphitePill(cornerRadius: 13)
                        .matchedGeometryEffect(id: "quickClipSelection", in: selectionNamespace)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var title: String {
        switch item.kind {
        case .text: return item.previewTitle
        case .image: return "图片"
        }
    }

    @ViewBuilder
    private var itemPreview: some View {
        switch item.kind {
        case .text:
            Image(systemName: "doc.text")
                .font(.system(size: 15, weight: .regular))
                .foregroundStyle(.secondary)
                .frame(width: 24, height: 24)
        case .image:
            if let data = item.thumbnailJPEGData {
                ClipboardRowThumbnail(data: data)
                    .frame(width: 30, height: 24)
                    .clipShape(RoundedRectangle(cornerRadius: 5))
                    .overlay(
                        RoundedRectangle(cornerRadius: 5)
                            .stroke(Color.secondary.opacity(0.22), lineWidth: 1)
                    )
            } else {
                Image(systemName: "photo")
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.secondary)
                    .frame(width: 24, height: 24)
            }
        }
    }
}

/// Keep a small bitmap only while the row is on screen. The detail view
/// continues to use the full JPEG preview.
private struct ClipboardRowThumbnail: View {
    let data: Data
    @State private var image: CGImage?

    var body: some View {
        ZStack {
            if let image {
                Image(decorative: image, scale: 2)
                    .resizable()
                    .scaledToFill()
            }
        }
        .onAppear { image = clipboardThumbnail(from: data, maxPixel: 96) }
        .onDisappear { image = nil }
    }
}
