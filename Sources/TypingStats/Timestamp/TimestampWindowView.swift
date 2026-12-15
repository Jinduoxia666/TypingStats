import SwiftUI

struct TimestampWindowView: View {
    @ObservedObject var model: TimestampViewModel
    @AppStorage("timestampWindowPinned") private var pinned = false
    @FocusState private var inputFocused: Bool
    @Namespace private var rowSelectionNamespace
    let close: () -> Void
    let setPinned: (Bool) -> Void
    let onSelectItem: (TimestampConversionItem) -> Void

    var body: some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Label("时间戳转换", systemImage: "clock.arrow.circlepath")
                    .font(.subheadline.bold())
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .frame(height: 26)
                    .overlay { WindowDragRegion().accessibilityHidden(true) }
                Button {
                    pinned.toggle()
                    setPinned(pinned)
                } label: {
                    Image(systemName: pinned ? "pin.fill" : "pin")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(LiquidGlassButtonStyle(
                    variant: pinned ? .obsidianPrimary : .clear,
                    horizontalPadding: 8,
                    verticalPadding: 6
                ))
                .help(pinned ? "取消固定" : "固定窗口")
                .accessibilityLabel(pinned ? "取消固定" : "固定窗口")

                Button(action: close) {
                    Image(systemName: "xmark")
                        .font(.system(size: 11, weight: .semibold))
                }
                .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 8, verticalPadding: 6))
                .help("关闭时间戳转换")
                .accessibilityLabel("关闭时间戳转换")
            }

            HStack(spacing: 8) {
                Image(systemName: "magnifyingglass")
                    .font(.system(size: 13))
                    .foregroundStyle(.secondary)
                TextField("输入秒／毫秒时间戳或日期时间", text: $model.input)
                    .accessibilityLabel("时间戳或日期时间")
                    .textFieldStyle(.plain)
                    .font(.system(size: 13, design: .monospaced))
                    .focused($inputFocused)
                if !model.input.isEmpty {
                    Button {
                        model.input = ""
                        inputFocused = true
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("清空输入")
                }
            }
            .padding(.horizontal, 12)
            .frame(height: 38)
            .liquidGlassWell(cornerRadius: 13)

            VStack(spacing: 3) {
                ForEach(Array(model.items.enumerated()), id: \.element.id) { index, item in
                    TimestampToolRow(
                        item: item,
                        isSelected: model.selectionIndex == index,
                        selectionNamespace: rowSelectionNamespace
                    ) {
                        model.select(at: index)
                        onSelectItem(item)
                    }
                    .onHover { hovering in
                        if hovering {
                            withAnimation(.spring(response: 0.24, dampingFraction: 0.78)) {
                                model.select(at: index)
                            }
                        }
                    }
                    .help(pinned || !model.canPasteBack ? "点击复制：\(item.value)" : "点击粘贴：\(item.value)")
                }
                Spacer(minLength: 0)
            }

            HStack {
                if let copiedValue = model.copiedValue {
                    Label("已复制 \(copiedValue)", systemImage: "checkmark")
                        .foregroundStyle(LiquidGlassTheme.chartEmerald)
                } else if !model.input.isEmpty && !TimestampConversionItem.isConvertibleInput(model.input) {
                    Text("未识别输入，请输入时间戳或 yyyy-MM-dd HH:mm:ss")
                } else if !pinned && model.canPasteBack {
                    Text("回车或点击粘贴 · Esc 关闭 · \(TimeZone.current.identifier)")
                } else {
                    Text("点击结果或回车复制 · Esc 关闭 · \(TimeZone.current.identifier)")
                }
                Spacer(minLength: 0)
            }
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
        .padding(16)
        .frame(width: 500, height: 374)
        .background { WindowDragRegion().accessibilityHidden(true) }
        .liquidGlassCard(cornerRadius: 24, elevated: true)
        .onAppear { inputFocused = true }
        .onChange(of: model.focusToken) {
            inputFocused = true
        }
        .onChange(of: model.input) {
            model.select(at: 0)
            model.copiedValue = nil
        }
    }
}

struct TimestampToolRow: View {
    let item: TimestampConversionItem
    let isSelected: Bool
    let selectionNamespace: Namespace.ID
    let onSelect: () -> Void

    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: 12) {
                Image(systemName: iconName)
                    .font(.system(size: 15, weight: .medium))
                    .frame(width: 22)
                    .foregroundStyle(isSelected ? Color.primary : Color.secondary)

                VStack(alignment: .leading, spacing: 2) {
                    Text(item.title)
                        .font(.system(size: 13, weight: .semibold))
                    Text(item.subtitle)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }

                Spacer()

                Text(item.value)
                    .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)
            }
            .foregroundStyle(isSelected ? Color.primary : Color.primary.opacity(0.82))
            .padding(.leading, 14)
            .padding(.trailing, 12)
            .frame(height: 44)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                if isSelected {
                    FrostedGraphitePill(cornerRadius: 13)
                        .matchedGeometryEffect(id: "tsSelection", in: selectionNamespace)
                }
            }
            .contentShape(RoundedRectangle(cornerRadius: 13, style: .continuous))
        }
        .buttonStyle(.plain)
    }

    private var iconName: String {
        item.id.contains("string") ? "calendar" : "number"
    }
}
