import Combine

@MainActor
final class ClipboardViewModel: ObservableObject {
    @Published private(set) var items: [ClipboardHistoryItem] = []
    @Published private(set) var selectionIndex = 0
    @Published private(set) var shortcut = ClipboardShortcut.defaultValue

    private var onClear: () -> Void = {}
    private var onPaste: (ClipboardHistoryItem) -> Void = { _ in }
    private var onCopy: (ClipboardHistoryItem) -> Void = { _ in }
    private var onPin: (ClipboardHistoryItem) -> Void = { _ in }
    @Published var quickSearch = "" { didSet { refreshResults(reset: true) } }
    @Published var quickFilter = ClipboardFilter.all { didSet { refreshResults(reset: true) } }
    @Published private(set) var quickItems: [ClipboardHistoryItem] = []

    private func refreshResults(reset: Bool) {
        quickItems = quickFilter.apply(to: items, search: quickSearch)
        select(at: reset ? 0 : selectionIndex)
    }

    func configure(
        onClear: @escaping () -> Void,
        onPaste: @escaping (ClipboardHistoryItem) -> Void,
        onCopy: @escaping (ClipboardHistoryItem) -> Void,
        onPin: @escaping (ClipboardHistoryItem) -> Void
    ) {
        self.onClear = onClear
        self.onPaste = onPaste
        self.onCopy = onCopy
        self.onPin = onPin
    }

    func update(items: [ClipboardHistoryItem]) {
        if self.items != items {
            self.items = items
            refreshResults(reset: false)
        }
    }

    func update(shortcut: ClipboardShortcut) {
        if self.shortcut != shortcut {
            self.shortcut = shortcut
        }
    }

    func clear() {
        onClear()
    }

    func paste(_ item: ClipboardHistoryItem) {
        onPaste(item)
    }

    func select(at index: Int) {
        let next = max(0, min(index, quickItems.count - 1))
        if selectionIndex != next { selectionIndex = next }
    }

    func copy(_ item: ClipboardHistoryItem) { onCopy(item) }
    func togglePin(_ item: ClipboardHistoryItem) { onPin(item) }

    func pasteQuickItem(at index: Int) {
        guard quickItems.indices.contains(index) else { return }
        paste(quickItems[index])
    }
}
