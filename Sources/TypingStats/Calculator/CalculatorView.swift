import SwiftUI

struct CalculatorView: View {
    @ObservedObject var model: CalculatorModel
    @AppStorage("calculatorTheme") private var themeChoice = "glass"
    @AppStorage("calculatorPinned") private var pinned = false
    var close: () -> Void
    var setPinned: (Bool) -> Void
    var resize: (Bool) -> Void
    private var theme: CalculatorTheme { CalculatorTheme(rawValue: themeChoice) ?? .cream }
    private var glass: Bool { themeChoice == "glass" }
    private let keys = ["C", "(", ")", "÷", "7", "8", "9", "×", "4", "5", "6", "−",
                        "1", "2", "3", "+", "0", ".", "⌫", "="]

    static func panelSize(scientific: Bool) -> CGSize {
        CGSize(width: scientific ? 484 : 310, height: 422)
    }

    var body: some View {
        let size = Self.panelSize(scientific: model.scientific)
        VStack(spacing: 12) {
            HStack(spacing: 10) {
                Text("桌面计算器")
                    .font(.system(size: 12, weight: .semibold))
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay { WindowDragRegion().accessibilityHidden(true) }
                Button(model.scientific ? "普通" : "科学") { model.press("SCI") }
                    .accessibilityLabel("切换科学模式")
                if model.scientific {
                    Button(model.degrees ? "DEG" : "RAD") { model.press("DEG") }
                        .accessibilityLabel("切换角度单位")
                }
                Menu {
                    ForEach(["±", "%", "00"], id: \.self) { key in
                        Button(key) { model.press(key) }
                    }
                    Divider()
                    Picker("配色", selection: $themeChoice) {
                        Text("液态玻璃").tag("glass")
                        ForEach(CalculatorTheme.allCases) { Text($0.name).tag($0.rawValue) }
                    }
                } label: { Image(systemName: "ellipsis.circle") }
                .menuStyle(.borderlessButton).menuIndicator(.hidden).fixedSize()
                .help("更多运算与配色").accessibilityLabel("更多运算与配色")
                Button {
                    pinned.toggle()
                    setPinned(pinned)
                } label: { Image(systemName: pinned ? "pin.fill" : "pin") }
                .help(pinned ? "取消置顶" : "始终置顶").accessibilityLabel(pinned ? "取消置顶" : "始终置顶")
                Button(action: close) { Image(systemName: "xmark").frame(width: 16, height: 16) }
                    .buttonStyle(LiquidGlassButtonStyle(variant: .clear, horizontalPadding: 6, verticalPadding: 6))
                    .help("关闭计算器").accessibilityLabel("关闭计算器")
            }
            .buttonStyle(.plain)
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(glass ? Color.primary : theme.ink)
            .frame(height: 28)

            VStack(alignment: .trailing, spacing: 2) {
                ScrollViewReader { proxy in
                    ScrollView(.vertical) {
                        Text(model.expression)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                            .fixedSize(horizontal: false, vertical: true)
                            .opacity(0.7)
                            .accessibilityLabel("计算式").accessibilityValue(model.expression)
                            .textSelection(.enabled)
                        Color.clear.frame(height: 1).id("expressionEnd")
                    }
                    .frame(height: 20)
                    .onChange(of: model.expression) { _ in proxy.scrollTo("expressionEnd", anchor: .bottom) }
                }
                Text(model.display)
                    .font(.system(size: 30, weight: .bold, design: .monospaced))
                    .lineLimit(1).minimumScaleFactor(0.25)
                    .frame(maxWidth: .infinity, alignment: .trailing)
                    .accessibilityLabel("计算结果")
                    .accessibilityValue(model.display)
            }
            .foregroundStyle(glass ? Color.primary : Color(red: 0.15, green: 0.18, blue: 0.12))
            .padding(.horizontal, 14)
            .frame(height: 86)
            .background {
                if glass {
                    Color.clear.liquidGlassWell(cornerRadius: 16)
                } else {
                    RoundedRectangle(cornerRadius: 16).fill(theme.screen)
                }
            }

            HStack(spacing: 16) {
                if model.scientific {
                    keypad(CalculatorModel.scientificKeys, columns: 3)
                        .frame(width: 158)
                }
                keypad(keys, columns: 4)
            }
        }
        .padding(16)
        .frame(width: size.width, height: size.height)
        .background { WindowDragRegion().accessibilityHidden(true) }
        .background {
            if glass {
                Color.clear.liquidGlassCard(cornerRadius: 26, elevated: true)
            } else {
                RoundedRectangle(cornerRadius: 26).fill(theme.shell.gradient)
            }
        }
        .onChange(of: model.scientific) { value in
            UserDefaults.standard.set(value, forKey: "calculatorScientific")
            resize(value)
        }
        .onChange(of: model.degrees) { UserDefaults.standard.set(!$0, forKey: "calculatorRadians") }
        .preferredColorScheme(glass ? nil : (theme == .cocoa ? .dark : .light))
    }

    private func keypad(_ labels: [String], columns: Int) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8), count: columns), spacing: 8) {
            ForEach(labels, id: \.self) { key in
                let button = Button { model.press(key) } label: {
                    Text(key)
                        .font(.system(size: 14, weight: .semibold, design: .monospaced))
                        .frame(maxWidth: .infinity)
                        .frame(height: 44)
                }
                .accessibilityLabel(key == "C" ? "清零" : key == "⌫" ? "退格" : key)
                if glass {
                    button.buttonStyle(LiquidGlassButtonStyle(
                        variant: key == "=" ? .obsidianPrimary : .clear,
                        horizontalPadding: 0, verticalPadding: 0, cornerRadius: 13
                    ))
                } else {
                    button.buttonStyle(CalculatorKeyStyle(color: keyColor(key), selected: model.operation == key))
                }
            }
        }
    }

    private func keyColor(_ key: String) -> Color {
        if ["C", "±", "%", "00"].contains(key) { return theme.accent }
        if ["÷", "×", "+", "−", "="].contains(key) { return theme.dark }
        return theme.number
    }
}

private struct CalculatorKeyStyle: ButtonStyle {
    let color: Color
    let selected: Bool

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundStyle(Color.white.opacity(0.95))
            .shadow(color: .black.opacity(0.2), radius: 1, y: 1)
            .background(color.gradient, in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(selected ? 0.85 : 0.3), lineWidth: selected ? 2 : 1))
            .shadow(color: .black.opacity(configuration.isPressed ? 0.1 : 0.3), radius: 1.5,
                    x: 0, y: configuration.isPressed ? 0 : 2)
            .offset(y: configuration.isPressed ? 2 : 0)
    }
}
