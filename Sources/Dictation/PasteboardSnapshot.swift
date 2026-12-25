import AppKit

/// A copy of everything on a pasteboard, so it can be put back after pasting.
struct PasteboardSnapshot {
    private let items: [[NSPasteboard.PasteboardType: Data]]

    init(of pasteboard: NSPasteboard) {
        items = (pasteboard.pasteboardItems ?? []).map { item in
            item.types.reduce(into: [:]) { contents, type in contents[type] = item.data(forType: type) }
        }
    }

    /// Does nothing if someone else wrote to the pasteboard in the meantime.
    func restore(to pasteboard: NSPasteboard, ifUnchangedSince changeCount: Int) {
        guard !items.isEmpty, pasteboard.changeCount == changeCount else { return }
        pasteboard.clearContents()
        pasteboard.writeObjects(items.map { contents in
            let item = NSPasteboardItem()
            contents.forEach { item.setData($1, forType: $0) }
            return item
        })
    }
}
