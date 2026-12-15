import SwiftUI

enum DeviceColor {
    /// Non-black, vibrant fluid-compatible palette for devices in charts.
    private static let otherDevicePalette: [Color] = [
        LiquidGlassTheme.chartViolet,
        LiquidGlassTheme.chartEmerald,
        LiquidGlassTheme.chartAmber,
        LiquidGlassTheme.chartPink,
        LiquidGlassTheme.chartIndigo,
        LiquidGlassTheme.chartTeal
    ]

    /// Vibrant non-black palette for Top App bars.
    private static let appPalette: [Color] = [
        LiquidGlassTheme.chartIndigo,
        LiquidGlassTheme.chartViolet,
        LiquidGlassTheme.chartSky,
        LiquidGlassTheme.chartEmerald,
        LiquidGlassTheme.chartAmber,
        LiquidGlassTheme.chartPink
    ]

    static func palette(for otherIDs: [String]) -> [String: Color] {
        Dictionary(uniqueKeysWithValues: Set(otherIDs).sorted().enumerated().map { index, id in
            (id, otherDevicePalette[index % otherDevicePalette.count])
        })
    }

    static func appColor(at index: Int) -> Color {
        appPalette[index % appPalette.count]
    }
}
