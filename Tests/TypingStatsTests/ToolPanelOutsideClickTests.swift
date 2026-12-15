import XCTest
@testable import TypingStats

final class ToolPanelOutsideClickTests: XCTestCase {
    private let expanded = CGSize(width: 812, height: 512)

    func testClipboardCardsAndTransparentAreas() {
        func inside(_ x: CGFloat, _ y: CGFloat, preview: Bool = true) -> Bool {
            ClipboardPickerConfig.containsCard(CGPoint(x: x, y: y), size: expanded, hasPreview: preview)
        }

        XCTAssertTrue(inside(100, 40))
        XCTAssertTrue(inside(500, 450))
        XCTAssertTrue(inside(740, 215))
        XCTAssertFalse(inside(428, 440))
        XCTAssertFalse(inside(550, 140))
        XCTAssertFalse(inside(500, 450, preview: false))
        XCTAssertFalse(inside(1, 1))
        XCTAssertFalse(inside(811, 511))
    }

    func testShortAndSingleColumnClipboardPanels() {
        XCTAssertTrue(ClipboardPickerConfig.containsCard(
            CGPoint(x: 500, y: 40), size: CGSize(width: 812, height: 280), hasPreview: true
        ))
        XCTAssertFalse(ClipboardPickerConfig.containsCard(
            CGPoint(x: 500, y: 240), size: CGSize(width: 420, height: 280), hasPreview: true
        ))
    }

    func testTimestampCardIncludesControlsButExcludesClearCorners() {
        let size = CGSize(width: 500, height: 374)
        XCTAssertTrue(ToolPanelOutsideClickMonitor.containsCard(CGPoint(x: 468, y: 344), size: size))
        XCTAssertFalse(ToolPanelOutsideClickMonitor.containsCard(CGPoint(x: 499, y: 373), size: size))
        XCTAssertFalse(ToolPanelOutsideClickMonitor.containsCard(CGPoint(x: -10, y: 240), size: size))
    }
}
