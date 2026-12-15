import Foundation

enum ClipboardPickerConfig {
    static let width = 420.0
    static let spacing = 16.0
    static let previewWidth = 376.0
    static let previewHeight = 324.0
    static let expandedWidth = width + spacing + previewWidth
    static let rowHeight = 36.0
    static let maxListHeight = 380.0

    static func containsCard(_ point: CGPoint, size: CGSize, hasPreview: Bool) -> Bool {
        let listSize = CGSize(width: width, height: size.height)
        if ToolPanelOutsideClickMonitor.containsCard(point, size: listSize) { return true }
        guard hasPreview, size.width >= expandedWidth else { return false }
        // AppKit coordinates start at the bottom left. Both cards align at the top.
        let height = min(size.height, previewHeight)
        let local = CGPoint(x: point.x - width - spacing, y: point.y - (size.height - height))
        return ToolPanelOutsideClickMonitor.containsCard(local, size: CGSize(width: previewWidth, height: height))
    }
}
