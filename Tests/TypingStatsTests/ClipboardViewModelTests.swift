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

    func testPinDecodesFromLegacyAndNewHistory() throws {
        for pin in [nil, true, false] as [Bool?] {
            let data = try JSONEncoder().encode(item("example", pinned: pin))
            XCTAssertEqual(try JSONDecoder().decode(ClipboardHistoryItem.self, from: data).pinned, pin)
        }
    }
}
