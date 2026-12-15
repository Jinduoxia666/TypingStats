import AppKit
import SwiftUI

// MARK: - Liquid Glass Theme Tokens

enum LiquidGlassTheme {
    // Fluid Wallpaper Palette
    static let fluidBaseStart = Color(red: 0.953, green: 0.910, blue: 1.000) // #f3e8ff
    static let fluidBaseMid   = Color(red: 0.878, green: 0.949, blue: 0.996) // #e0f2fe
    static let fluidBaseEnd   = Color(red: 0.988, green: 0.906, blue: 0.953) // #fce7f3

    static let orbIndigo = Color(red: 0.506, green: 0.549, blue: 0.973) // #818cf8
    static let orbRose   = Color(red: 0.957, green: 0.447, blue: 0.714) // #f472b6
    static let orbSky    = Color(red: 0.220, green: 0.741, blue: 0.973) // #38bdf8
    static let orbAmber  = Color(red: 0.984, green: 0.749, blue: 0.141) // #fbbf24

    // Obsidian Primary (Light & Dark)
    static func obsidianTop(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.95)
            : Color(red: 0.180, green: 0.192, blue: 0.227).opacity(0.94)
    }

    static func obsidianBottom(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.910, green: 0.922, blue: 0.949).opacity(0.90)
            : Color(red: 0.078, green: 0.086, blue: 0.106).opacity(0.98)
    }

    static func obsidianForeground(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color(red: 0.067, green: 0.071, blue: 0.078) : .white
    }

    // Frosted Graphite Selection Pill (No macOS Blue)
    static func pillFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.14)
            : Color(red: 0.067, green: 0.094, blue: 0.153).opacity(0.08)
    }

    static func pillBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.20)
            : Color(red: 0.067, green: 0.094, blue: 0.153).opacity(0.12)
    }

    static func pillAccent(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? .white : Color(red: 0.094, green: 0.106, blue: 0.125)
    }

    // Glass Surfaces (Matched to Prototype --glass-alpha: 0.72)
    static func windowVeil(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.086, green: 0.094, blue: 0.125).opacity(0.66)
            : Color.white.opacity(0.72)
    }

    static func cardFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.118, green: 0.133, blue: 0.173).opacity(0.68)
            : Color.white.opacity(0.64)
    }

    static func dockFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color(red: 0.118, green: 0.133, blue: 0.173).opacity(0.78)
            : Color.white.opacity(0.72)
    }

    static func cardBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.14) : Color.white.opacity(0.92)
    }

    static func wellFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.black.opacity(0.28)
            : Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.045)
    }

    static func wellBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.09)
            : Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.075)
    }

    static func trackFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.black.opacity(0.32)
            : Color(red: 0.059, green: 0.090, blue: 0.165).opacity(0.06)
    }

    static func clearButtonFill(_ scheme: ColorScheme) -> Color {
        scheme == .dark ? Color.white.opacity(0.09) : Color.white.opacity(0.72)
    }

    static func clearButtonBorder(_ scheme: ColorScheme) -> Color {
        scheme == .dark
            ? Color.white.opacity(0.16)
            : Color(red: 0.067, green: 0.094, blue: 0.153).opacity(0.10)
    }

    // Non-black Vibrant Chart Colors
    static let chartSky     = Color(red: 0.055, green: 0.647, blue: 0.914) // #0ea5e9
    static let chartViolet  = Color(red: 0.545, green: 0.361, blue: 0.965) // #8b5cf6
    static let chartEmerald = Color(red: 0.063, green: 0.725, blue: 0.506) // #10b981
    static let chartIndigo  = Color(red: 0.388, green: 0.400, blue: 0.945) // #6366f1
    static let chartAmber   = Color(red: 0.961, green: 0.620, blue: 0.043) // #f59e0b
    static let chartPink    = Color(red: 0.925, green: 0.282, blue: 0.600) // #ec4899
    static let chartTeal    = Color(red: 0.078, green: 0.722, blue: 0.651) // #14b8a6
}

// MARK: - Fluid Wallpaper Background

struct FluidWallpaperBackground: View {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency
    @State private var drift = false

    var body: some View {
        ZStack {
            if colorScheme == .dark {
                LinearGradient(
                    colors: [
                        Color(red: 0.055, green: 0.067, blue: 0.098),
                        Color(red: 0.086, green: 0.098, blue: 0.145)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            } else {
                LinearGradient(
                    colors: [
                        LiquidGlassTheme.fluidBaseStart,
                        LiquidGlassTheme.fluidBaseMid,
                        LiquidGlassTheme.fluidBaseEnd
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            }

            if !reduceTransparency {
                GeometryReader { geo in
                    let w = geo.size.width
                    let h = geo.size.height
                    let orbOpacity = colorScheme == .dark ? 0.20 : 0.78

                    ZStack {
                        Circle()
                            .fill(RadialGradient(
                                colors: [Color(red: 0.77, green: 0.71, blue: 0.99).opacity(orbOpacity), LiquidGlassTheme.orbIndigo.opacity(orbOpacity), .clear],
                                center: .center, startRadius: 10, endRadius: max(w, h) * 0.42
                            ))
                            .frame(width: max(w, h) * 0.85, height: max(w, h) * 0.85)
                            .offset(
                                x: -w * 0.39 + (drift ? 24 : -12),
                                y: -h * 0.28 + (drift ? 18 : -10)
                            )

                        Circle()
                            .fill(RadialGradient(
                                colors: [Color(red: 0.98, green: 0.81, blue: 0.91).opacity(orbOpacity), LiquidGlassTheme.orbRose.opacity(orbOpacity), .clear],
                                center: .center, startRadius: 10, endRadius: max(w, h) * 0.38
                            ))
                            .frame(width: max(w, h) * 0.76, height: max(w, h) * 0.76)
                            .offset(
                                x: w * 0.40 + (drift ? -20 : 14),
                                y: -h * 0.10 + (drift ? 22 : -14)
                            )

                        Circle()
                            .fill(RadialGradient(
                                colors: [Color(red: 0.73, green: 0.90, blue: 0.99).opacity(orbOpacity), LiquidGlassTheme.orbSky.opacity(orbOpacity), .clear],
                                center: .center, startRadius: 10, endRadius: max(w, h) * 0.38
                            ))
                            .frame(width: max(w, h) * 0.76, height: max(w, h) * 0.76)
                            .offset(
                                x: -w * 0.06 + (drift ? 16 : -18),
                                y: h * 0.48 + (drift ? -16 : 12)
                            )

                        Circle()
                            .fill(RadialGradient(
                                colors: [LiquidGlassTheme.orbAmber.opacity(orbOpacity * 0.65), .clear],
                                center: .center, startRadius: 10, endRadius: max(w, h) * 0.28
                            ))
                            .frame(width: max(w, h) * 0.56, height: max(w, h) * 0.56)
                            .offset(
                                x: w * 0.12 + (drift ? -14 : 12),
                                y: h * 0.08 + (drift ? 12 : -12)
                            )
                    }
                    .frame(width: w, height: h)
                    .blur(radius: 68)
                }
            }

            // Luminous frosted window veil matching prototype .liquid-glass panel
            Rectangle()
                .fill(LiquidGlassTheme.windowVeil(colorScheme))
        }
        .ignoresSafeArea()
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 20).repeatForever(autoreverses: true)) {
                drift = true
            }
        }
    }
}

// MARK: - Glass Card & Well View Modifiers

struct LiquidGlassCardModifier: ViewModifier {
    let cornerRadius: CGFloat
    let elevated: Bool
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background {
                Group {
                    if reduceTransparency {
                        shape.fill(Color(nsColor: .windowBackgroundColor))
                    } else if elevated {
                        shape.fill(.ultraThinMaterial)
                            .overlay(shape.fill(LiquidGlassTheme.dockFill(colorScheme)))
                    } else {
                        shape.fill(LiquidGlassTheme.cardFill(colorScheme))
                    }
                }
                .shadow(
                    color: Color.black.opacity(colorScheme == .dark ? (elevated ? 0.42 : 0.28) : (elevated ? 0.08 : 0.045)),
                    radius: elevated ? 18 : 8,
                    x: 0,
                    y: elevated ? 10 : 5
                )
            }
            .overlay {
                shape
                    .strokeBorder(
                        LinearGradient(
                            colors: [
                                LiquidGlassTheme.cardBorder(colorScheme),
                                LiquidGlassTheme.cardBorder(colorScheme).opacity(0.35),
                                LiquidGlassTheme.cardBorder(colorScheme).opacity(0.75)
                            ],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        lineWidth: 1
                    )
                    .allowsHitTesting(false)
            }
    }
}

struct LiquidGlassWellModifier: ViewModifier {
    let cornerRadius: CGFloat
    @Environment(\.colorScheme) private var colorScheme

    func body(content: Content) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        content
            .background(LiquidGlassTheme.wellFill(colorScheme), in: shape)
            .overlay {
                shape.strokeBorder(LiquidGlassTheme.wellBorder(colorScheme), lineWidth: 1)
                    .allowsHitTesting(false)
            }
    }
}

extension View {
    func liquidGlassCard(cornerRadius: CGFloat = 18, elevated: Bool = false) -> some View {
        modifier(LiquidGlassCardModifier(cornerRadius: cornerRadius, elevated: elevated))
    }

    func liquidGlassWell(cornerRadius: CGFloat = 12) -> some View {
        modifier(LiquidGlassWellModifier(cornerRadius: cornerRadius))
    }
}

// MARK: - Frosted Graphite Selection Pill (with 3pt Left Accent Bar)

struct FrostedGraphitePill: View {
    var cornerRadius: CGFloat = 12
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        shape
            .fill(LiquidGlassTheme.pillFill(colorScheme))
            .overlay {
                shape.strokeBorder(LiquidGlassTheme.pillBorder(colorScheme), lineWidth: 1)
            }
            .overlay(alignment: .leading) {
                Capsule()
                    .fill(LiquidGlassTheme.pillAccent(colorScheme))
                    .frame(width: 3)
                    .padding(.vertical, 8)
                    .padding(.leading, 3)
            }
            .shadow(
                color: Color.black.opacity(colorScheme == .dark ? 0.25 : 0.05),
                radius: 6,
                x: 0,
                y: 2
            )
    }
}

// MARK: - Liquid Glass Buttons (Obsidian Primary & Clear Secondary + Elastic Pull)

enum LiquidGlassButtonVariant {
    case obsidianPrimary
    case clear
    case danger
}

struct LiquidGlassButtonStyle: ButtonStyle {
    let variant: LiquidGlassButtonVariant
    var horizontalPadding: CGFloat = 14
    var verticalPadding: CGFloat = 7
    var cornerRadius: CGFloat? = nil

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        LiquidGlassButtonBody(
            configuration: configuration,
            variant: variant,
            horizontalPadding: horizontalPadding,
            verticalPadding: verticalPadding,
            cornerRadius: cornerRadius,
            colorScheme: colorScheme,
            isEnabled: isEnabled
        )
    }
}

private struct LiquidGlassButtonBody: View {
    let configuration: ButtonStyle.Configuration
    let variant: LiquidGlassButtonVariant
    let horizontalPadding: CGFloat
    let verticalPadding: CGFloat
    let cornerRadius: CGFloat?
    let colorScheme: ColorScheme
    let isEnabled: Bool

    @State private var isHovered = false

    var body: some View {
        let isCapsule = cornerRadius == nil
        configuration.label
            .font(.system(size: 12, weight: variant == .obsidianPrimary ? .semibold : .medium))
            .foregroundStyle(foregroundColor)
            .padding(.horizontal, horizontalPadding)
            .padding(.vertical, verticalPadding)
            .background {
                if isCapsule {
                    backgroundShape(Capsule())
                } else {
                    backgroundShape(RoundedRectangle(cornerRadius: cornerRadius ?? 12, style: .continuous))
                }
            }
            .overlay {
                if isCapsule {
                    borderShape(Capsule())
                } else {
                    borderShape(RoundedRectangle(cornerRadius: cornerRadius ?? 12, style: .continuous))
                }
            }
            .shadow(
                color: shadowColor,
                radius: configuration.isPressed ? 3 : (variant == .obsidianPrimary ? 10 : 6),
                x: 0,
                y: configuration.isPressed ? 1 : (variant == .obsidianPrimary ? 5 : 2)
            )
            .scaleEffect(configuration.isPressed ? 0.96 : (isHovered ? 1.015 : 1.0))
            .opacity(isEnabled ? 1.0 : 0.45)
            .animation(.spring(response: 0.26, dampingFraction: 0.68), value: configuration.isPressed)
            .animation(.easeOut(duration: 0.16), value: isHovered)
            .onHover { isHovered = $0 }
    }

    private var foregroundColor: Color {
        switch variant {
        case .obsidianPrimary:
            return LiquidGlassTheme.obsidianForeground(colorScheme)
        case .clear:
            return .primary
        case .danger:
            return isHovered ? Color.red : .primary.opacity(0.85)
        }
    }

    private var shadowColor: Color {
        switch variant {
        case .obsidianPrimary:
            return Color.black.opacity(colorScheme == .dark ? 0.45 : 0.26)
        case .clear, .danger:
            return Color.black.opacity(colorScheme == .dark ? 0.24 : 0.06)
        }
    }

    @ViewBuilder
    private func backgroundShape<S: InsettableShape>(_ shape: S) -> some View {
        switch variant {
        case .obsidianPrimary:
            shape.fill(
                LinearGradient(
                    colors: [
                        LiquidGlassTheme.obsidianTop(colorScheme),
                        LiquidGlassTheme.obsidianBottom(colorScheme)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
        case .clear:
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.fill(LiquidGlassTheme.clearButtonFill(colorScheme).opacity(isHovered ? 1.0 : 0.78)))
        case .danger:
            shape
                .fill(.ultraThinMaterial)
                .overlay(shape.fill(isHovered ? Color.red.opacity(0.12) : LiquidGlassTheme.clearButtonFill(colorScheme).opacity(0.75)))
        }
    }

    @ViewBuilder
    private func borderShape<S: InsettableShape>(_ shape: S) -> some View {
        switch variant {
        case .obsidianPrimary:
            shape.strokeBorder(
                Color.white.opacity(colorScheme == .dark ? 0.8 : 0.22),
                lineWidth: 1
            )
        case .clear:
            shape.strokeBorder(
                LiquidGlassTheme.clearButtonBorder(colorScheme),
                lineWidth: 1
            )
        case .danger:
            shape.strokeBorder(
                isHovered ? Color.red.opacity(0.32) : LiquidGlassTheme.clearButtonBorder(colorScheme),
                lineWidth: 1
            )
        }
    }
}

// MARK: - Liquid Glass Toggle (Obsidian / Graphite, Zero macOS Blue)

struct LiquidGlassToggleStyle: ToggleStyle {
    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 8) {
            configuration.label
            Button {
                withAnimation(.spring(response: 0.26, dampingFraction: 0.72)) {
                    configuration.isOn.toggle()
                }
            } label: {
                ZStack(alignment: configuration.isOn ? .trailing : .leading) {
                    Capsule()
                        .fill(
                            configuration.isOn
                                ? (colorScheme == .dark ? Color.white.opacity(0.92) : Color(red: 0.094, green: 0.106, blue: 0.125))
                                : Color.primary.opacity(colorScheme == .dark ? 0.16 : 0.14)
                        )
                        .frame(width: 34, height: 20)
                    Circle()
                        .fill(configuration.isOn && colorScheme == .dark ? Color(red: 0.067, green: 0.071, blue: 0.078) : Color.white)
                        .frame(width: 16, height: 16)
                        .shadow(color: Color.black.opacity(0.20), radius: 2, x: 0, y: 1)
                        .padding(2)
                }
            }
            .buttonStyle(.plain)
            .opacity(isEnabled ? 1.0 : 0.45)
            .accessibilityAddTraits(.isButton)
            .accessibilityValue(configuration.isOn ? "已开启" : "已关闭")
        }
    }
}

// MARK: - GlassCounter Animated Text (onemorethink Tabs v3.4.8)

struct GlassCounterText: View {
    let text: String
    var font: Font = .system(size: 52, weight: .bold, design: .rounded)

    var body: some View {
        Text(text)
            .font(font)
            .monospacedDigit()
            .contentTransition(.numericText())
            .animation(.spring(response: 0.36, dampingFraction: 0.76), value: text)
    }
}

// MARK: - Liquid Glass Tabs (GlassLens: Traveling Clear Lens + Press & Drag to Scrub)

struct LiquidGlassTabItem<ID: Hashable>: Identifiable {
    let id: ID
    let title: String
    var systemImage: String? = nil
    var help: String? = nil
}

struct LiquidGlassTabs<Selection: Hashable>: View {
    let items: [LiquidGlassTabItem<Selection>]
    @Binding var selection: Selection
    var compact: Bool = false
    var expands: Bool = false
    var dockStyle: Bool = false

    @Environment(\.colorScheme) private var colorScheme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    @State private var itemFrames: [Selection: CGRect] = [:]
    @State private var isDragging = false
    @State private var isLensActive = false
    @State private var dragCenterX: CGFloat? = nil
    @State private var dragVelocityStretch: CGFloat = 0
    @State private var hoveredID: Selection? = nil
    @State private var lastDragX: CGFloat = 0
    @State private var settleTask: Task<Void, Never>? = nil

    private let trackCoordinateSpace = "LiquidGlassTabsTrack"

    var body: some View {
        let padding: CGFloat = dockStyle ? 5 : 3
        HStack(spacing: dockStyle ? 2 : 1) {
            ForEach(items) { item in
                let isSelected = selection == item.id
                Button {
                    if selection != item.id {
                        withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.74)) {
                            selection = item.id
                        }
                    }
                } label: {
                    tabLabel(item)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(item.title)
                .accessibilityValue(isSelected ? "已选中" : "")
                .accessibilityAddTraits(isSelected ? [.isButton, .isSelected] : [.isButton])
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: TabFramePreferenceKey<Selection>.self,
                            value: [item.id: geo.frame(in: .named(trackCoordinateSpace))]
                        )
                    }
                )
            }
        }
        .padding(padding)
        .background(alignment: .topLeading) {
            if !isLensActive {
                indicatorPill(isLens: false)
            }
        }
        .overlay(alignment: .topLeading) {
            if isLensActive {
                indicatorPill(isLens: true)
            }
        }
        .coordinateSpace(name: trackCoordinateSpace)
        .background {
            trackBackground
        }
        .overlay {
            Capsule()
                .strokeBorder(
                    dockStyle
                        ? LiquidGlassTheme.cardBorder(colorScheme)
                        : LiquidGlassTheme.wellBorder(colorScheme),
                    lineWidth: dockStyle ? 1 : 0.75
                )
                .allowsHitTesting(false)
        }
        .shadow(
            color: dockStyle ? Color.black.opacity(colorScheme == .dark ? 0.35 : 0.07) : .clear,
            radius: dockStyle ? 10 : 0,
            x: 0,
            y: dockStyle ? 8 : 0
        )
        .fixedSize(horizontal: !expands, vertical: true)
        .onPreferenceChange(TabFramePreferenceKey<Selection>.self) { frames in
            itemFrames = frames
        }
        .simultaneousGesture(
            DragGesture(minimumDistance: 4, coordinateSpace: .named(trackCoordinateSpace))
                .onChanged { value in
                    handleDragChanged(value)
                }
                .onEnded { value in
                    handleDragEnded(value)
                }
        )
        .onChange(of: selection) { _ in
            guard !isDragging else { return }
            triggerTravelLens()
        }
    }

    @ViewBuilder
    private var trackBackground: some View {
        if dockStyle {
            if reduceTransparency {
                Capsule().fill(Color(nsColor: .windowBackgroundColor))
            } else {
                Capsule().fill(LiquidGlassTheme.dockFill(colorScheme))
            }
        } else {
            Capsule().fill(LiquidGlassTheme.trackFill(colorScheme))
        }
    }

    private func tabLabel(_ item: LiquidGlassTabItem<Selection>) -> some View {
        let isSelected = selection == item.id
        let isUnderLens = hoveredID == item.id && isLensActive
        return HStack(spacing: 5) {
            if let symbol = item.systemImage {
                Image(systemName: symbol)
                    .font(.system(size: dockStyle ? 12 : 11, weight: .medium))
            }
            Text(item.title)
                .font(.system(
                    size: dockStyle ? 12 : (compact ? 11 : 12),
                    weight: (isSelected || isUnderLens) ? .semibold : .medium
                ))
                .lineLimit(1)
        }
        .foregroundStyle((isSelected || isUnderLens) ? Color.primary : Color.secondary)
        .padding(.horizontal, dockStyle ? 14 : (compact ? 10 : 12))
        .frame(height: dockStyle ? 34 : (compact ? 24 : 28))
        .frame(maxWidth: expands ? .infinity : nil)
        .scaleEffect(isUnderLens ? 1.06 : 1.0)
        .animation(.spring(response: 0.22, dampingFraction: 0.72), value: isUnderLens)
        .contentShape(Capsule())
        .help(item.help ?? item.title)
    }

    @ViewBuilder
    private func indicatorPill(isLens: Bool) -> some View {
        let activeID = (isDragging ? hoveredID : nil) ?? selection
        if let frame = itemFrames[activeID] {
            let centerX = computeIndicatorCenterX(fallback: frame.midX, width: frame.width)
            let scaleX: CGFloat = isLens ? (1.06 + dragVelocityStretch) : 1.0
            let scaleY: CGFloat = isLens ? (1.18 - dragVelocityStretch * 0.25) : 1.0

            Capsule()
                .fill(
                    isLens
                        ? AnyShapeStyle(
                            RadialGradient(
                                colors: [
                                    Color.white.opacity(colorScheme == .dark ? 0.28 : 0.50),
                                    Color.white.opacity(colorScheme == .dark ? 0.05 : 0.10),
                                    Color.white.opacity(0.02)
                                ],
                                center: UnitPoint(x: 0.3, y: 0.18),
                                startRadius: 2,
                                endRadius: max(frame.width, 40) * 0.85
                            )
                        )
                        : AnyShapeStyle(
                            colorScheme == .dark
                                ? Color.white.opacity(0.18)
                                : Color.white.opacity(0.95)
                        )
                )
                .overlay {
                    if isLens {
                        // Top specular glint + chromatic caustic rim (cyan / violet / rose)
                        Capsule()
                            .strokeBorder(
                                LinearGradient(
                                    colors: [
                                        Color.white.opacity(colorScheme == .dark ? 0.65 : 0.95),
                                        LiquidGlassTheme.orbSky.opacity(0.45),
                                        LiquidGlassTheme.orbIndigo.opacity(0.42),
                                        LiquidGlassTheme.orbRose.opacity(0.42)
                                    ],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ),
                                lineWidth: 1.25
                            )
                    } else {
                        Capsule()
                            .strokeBorder(
                                colorScheme == .dark
                                    ? Color.white.opacity(0.22)
                                    : Color.black.opacity(0.06),
                                lineWidth: 0.75
                            )
                    }
                }
                .shadow(
                    color: Color.black.opacity(isLens ? (colorScheme == .dark ? 0.55 : 0.18) : (colorScheme == .dark ? 0.30 : 0.08)),
                    radius: isLens ? 12 : 4,
                    x: 0,
                    y: isLens ? 5 : 2
                )
                .frame(width: frame.width, height: frame.height)
                .scaleEffect(x: scaleX, y: scaleY)
                .offset(x: centerX - frame.width / 2, y: frame.minY)
                .allowsHitTesting(false)
                .animation(
                    isDragging
                        ? .interactiveSpring(response: 0.14, dampingFraction: 0.82)
                        : (reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.74)),
                    value: centerX
                )
                .animation(.spring(response: 0.24, dampingFraction: 0.74), value: isLens)
        }
    }

    private func computeIndicatorCenterX(fallback: CGFloat, width: CGFloat) -> CGFloat {
        guard isDragging, let rawX = dragCenterX else { return fallback }
        let frames = items.compactMap { itemFrames[$0.id] }
        guard let minMid = frames.map(\.midX).min(),
              let maxMid = frames.map(\.midX).max() else {
            return rawX
        }
        // Soft rubber-band resistance past track edges
        if rawX < minMid {
            return minMid - min(8, (minMid - rawX) * 0.22)
        }
        if rawX > maxMid {
            return maxMid + min(8, (rawX - maxMid) * 0.22)
        }
        return rawX
    }

    private func closestItem(to x: CGFloat) -> Selection? {
        items.min { a, b in
            let fa = itemFrames[a.id]?.midX ?? .greatestFiniteMagnitude
            let fb = itemFrames[b.id]?.midX ?? .greatestFiniteMagnitude
            return abs(fa - x) < abs(fb - x)
        }?.id
    }

    private func handleDragChanged(_ value: DragGesture.Value) {
        let moved = abs(value.translation.width) > 4
        if !isDragging {
            let pressedID = closestItem(to: value.startLocation.x)
            if pressedID == selection || moved {
                settleTask?.cancel()
                isDragging = true
                isLensActive = true
                lastDragX = value.location.x
                dragCenterX = value.location.x
                hoveredID = pressedID ?? selection
            }
        } else {
            let dx = abs(value.location.x - lastDragX)
            lastDragX = value.location.x
            dragVelocityStretch = min(0.16, dx * 0.012)
            dragCenterX = value.location.x
            hoveredID = closestItem(to: value.location.x)
        }
    }

    private func handleDragEnded(_ value: DragGesture.Value) {
        let target = closestItem(to: value.location.x)
        if isDragging {
            isDragging = false
            dragCenterX = nil
            dragVelocityStretch = 0
            if let target, target != selection {
                withAnimation(reduceMotion ? nil : .spring(response: 0.34, dampingFraction: 0.74)) {
                    selection = target
                }
            }
            hoveredID = nil
            scheduleLensSettle(delay: 0.16)
        } else if let target, target != selection {
            // Quick tap on another tab: glide the clear GlassLens across intermediate tabs
            withAnimation(reduceMotion ? nil : .spring(response: 0.36, dampingFraction: 0.74)) {
                selection = target
            }
        }
    }

    private func triggerTravelLens() {
        guard !reduceMotion else { return }
        settleTask?.cancel()
        isLensActive = true
        dragVelocityStretch = 0.08
        hoveredID = selection
        scheduleLensSettle(delay: 0.24)
    }

    private func scheduleLensSettle(delay: TimeInterval) {
        settleTask?.cancel()
        settleTask = Task {
            try? await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
            guard !Task.isCancelled else { return }
            await MainActor.run {
                withAnimation(.easeOut(duration: 0.18)) {
                    dragVelocityStretch = 0
                    hoveredID = nil
                    isLensActive = false
                }
            }
        }
    }
}

private struct TabFramePreferenceKey<ID: Hashable>: PreferenceKey {
    static var defaultValue: [ID: CGRect] { [:] }
    static func reduce(value: inout [ID: CGRect], nextValue: () -> [ID: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

// MARK: - Seamless Transparent Window Titlebar

struct TransparentTitleBarAccessor: NSViewRepresentable {
    var cornerRadius: CGFloat = 28

    func makeNSView(context: Context) -> AccessorView {
        let view = AccessorView()
        view.cornerRadius = cornerRadius
        return view
    }

    func updateNSView(_ nsView: AccessorView, context: Context) {
        nsView.cornerRadius = cornerRadius
        nsView.configureWindow()
    }

    final class AccessorView: NSView {
        var cornerRadius: CGFloat = 28

        override func viewDidMoveToWindow() {
            super.viewDidMoveToWindow()
            configureWindow()
        }

        func configureWindow() {
            guard let window else { return }
            window.titlebarAppearsTransparent = true
            window.titleVisibility = .hidden
            window.isMovableByWindowBackground = true
            // Keep the native title bar covered while SwiftUI lays out the full-size content.
            window.backgroundColor = .windowBackgroundColor
            window.isOpaque = true
            window.hasShadow = true
            if !window.styleMask.contains(.fullSizeContentView) {
                window.styleMask.insert(.fullSizeContentView)
            }
            if let contentView = window.contentView {
                contentView.wantsLayer = true
                contentView.layer?.cornerRadius = cornerRadius
                contentView.layer?.masksToBounds = true
            }
            window.invalidateShadow()
        }
    }
}
