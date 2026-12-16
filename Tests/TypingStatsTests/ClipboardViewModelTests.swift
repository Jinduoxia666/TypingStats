import AppKit
import XCTest
@testable import TypingStats

final class ClipboardViewModelTests: XCTestCase {
    private func item(_ text: String, pinned: Bool? = nil) -> ClipboardHistoryItem {
        ClipboardHistoryItem(id: UUID(), kind: .text, createdAt: Date(), text: text,
                             imageFileName: nil, thumbnailJPEGData: nil, contentHash: UUID().uuidString,
                             pinned: pinned)
    }

    @MainActor
    func testQuickPasteUsesOnlyVisibleRows() async {
        let model = ClipboardViewModel()
        var pasted: [ClipboardHistoryItem] = []
        model.configure(onClear: {}, onPaste: { pasted.append($0) }, onCopy: { _ in }, onPin: { _ in })
        let code = item("let value = 123", pinned: true)
        let note = item("Value 456")
        model.update(items: [note, code])
        model.select(at: 1)
        model.quickSearch = " 123 "
        XCTAssertEqual(model.selectionIndex, 0)
        model.pasteQuickItem(at: 0)
        model.pasteQuickItem(at: 1)
        model.quickSearch = "missing"
        model.pasteQuickItem(at: 0)
        XCTAssertEqual(pasted, [code])
        model.quickSearch = "VALUE"
        model.quickFilter = .code
        XCTAssertEqual(model.quickItems, [code])
        model.quickFilter = .text
        XCTAssertEqual(model.quickItems, [note])
        model.quickFilter = .pinned
        XCTAssertEqual(model.quickItems, [code])
        model.update(items: [note])
        XCTAssertTrue(model.quickItems.isEmpty)
    }

    func testRowThumbnailIsBoundedAndKeepsAspectRatio() throws {
        let bitmap = try XCTUnwrap(NSBitmapImageRep(
            bitmapDataPlanes: nil, pixelsWide: 640, pixelsHigh: 320, bitsPerSample: 8,
            samplesPerPixel: 3, hasAlpha: false, isPlanar: false, colorSpaceName: .deviceRGB,
            bytesPerRow: 0, bitsPerPixel: 0
        ))
        let data = try XCTUnwrap(bitmap.representation(using: .jpeg, properties: [:]))
        let row = try XCTUnwrap(clipboardThumbnail(from: data, maxPixel: 96))
        XCTAssertEqual(row.width, 96)
        XCTAssertEqual(row.height, 48)
        XCTAssertNil(clipboardThumbnail(from: Data(), maxPixel: 96))
    }

    func testShortTitleKeepsFullTextSearchable() {
        let prefix = String(repeating: "字", count: 160)
        let entry = item("   " + prefix + "needle")
        XCTAssertEqual(entry.previewTitle, prefix)
        XCTAssertEqual(ClipboardFilter.all.apply(to: [entry], search: "NEEDLE"), [entry])
        XCTAssertEqual(item("  \n ").previewTitle, "空文本")
    }

    func testPinDecodesFromLegacyAndNewHistory() throws {
        for pin in [nil, true, false] as [Bool?] {
            let data = try JSONEncoder().encode(item("example", pinned: pin))
            XCTAssertEqual(try JSONDecoder().decode(ClipboardHistoryItem.self, from: data).pinned, pin)
        }
    }
}
