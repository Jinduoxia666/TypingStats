import Foundation

enum ClipboardContentKind: String, Codable {
    case text
    case image
}

/// One clipboard entry. Image originals live as files on disk (see
/// ClipboardHistoryStore); the item carries only a small JPEG thumbnail, so a
/// screenshot-heavy history doesn't pin hundreds of MB of PNG data in memory.
struct ClipboardHistoryItem: Identifiable, Codable, Equatable {
    let id: UUID
    let kind: ClipboardContentKind
    let createdAt: Date
    let text: String?
    /// File name of the full-size PNG inside the store's images directory.
    let imageFileName: String?
    /// Downscaled preview used everywhere the UI shows the image.
    let thumbnailJPEGData: Data?
    let contentHash: String

    var pinned: Bool?

    var isCode: Bool {
        guard let text else { return false }
        let sample = text.prefix(1024).trimmingCharacters(in: .whitespacesAndNewlines)
        return ["func ", "def ", "class ", "import ", "const ", "let ", "var ", "function ", "#!", "public ", "SELECT "]
            .contains(where: sample.hasPrefix) || sample.contains("=>") || sample.contains("\":")
    }

    var previewTitle: String {
        switch kind {
        case .text:
            guard let text, let start = text.firstIndex(where: { !$0.isWhitespace }) else { return "空文本" }
            return text[start...].prefix(160).trimmingCharacters(in: .whitespacesAndNewlines)
        case .image:
            return "图片"
        }
    }
}

enum ClipboardFilter: String, CaseIterable {
    case all = "全部", pinned = "已固定", code = "代码", text = "文本", image = "图片"

    func apply(to items: [ClipboardHistoryItem], search: String) -> [ClipboardHistoryItem] {
        let query = search.trimmingCharacters(in: .whitespacesAndNewlines)
        return items.filter { item in
            guard query.isEmpty || (item.text ?? item.previewTitle).localizedCaseInsensitiveContains(query) else { return false }
            switch self {
            case .all: return true
            case .pinned: return item.pinned == true
            case .code: return item.isCode
            case .text: return item.kind == .text && !item.isCode
            case .image: return item.kind == .image
            }
        }
    }
}
