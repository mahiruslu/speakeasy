import AppKit
import Carbon.HIToolbox

struct Shortcut: Codable, Equatable {
    let keyCode: Int
    let modifiers: Int
    let keyLabel: String

    static let standard = Shortcut(keyCode: kVK_Space, modifiers: optionKey, keyLabel: "Space")

    var displayString: String {
        var symbols = ""
        if modifiers & controlKey != 0 { symbols += "⌃" }
        if modifiers & optionKey != 0 { symbols += "⌥" }
        if modifiers & shiftKey != 0 { symbols += "⇧" }
        if modifiers & cmdKey != 0 { symbols += "⌘" }
        return symbols + keyLabel
    }
}

extension Shortcut {
    private static let functionKeyLabels: [Int: String] = [
        kVK_F1: "F1", kVK_F2: "F2", kVK_F3: "F3", kVK_F4: "F4", kVK_F5: "F5",
        kVK_F6: "F6", kVK_F7: "F7", kVK_F8: "F8", kVK_F9: "F9", kVK_F10: "F10",
        kVK_F11: "F11", kVK_F12: "F12", kVK_F13: "F13", kVK_F14: "F14", kVK_F15: "F15",
        kVK_F16: "F16", kVK_F17: "F17", kVK_F18: "F18", kVK_F19: "F19", kVK_F20: "F20"
    ]

    private static let namedKeyLabels: [Int: String] = [
        kVK_Space: "Space", kVK_Return: "Return", kVK_Tab: "Tab", kVK_Delete: "Delete",
        kVK_LeftArrow: "←", kVK_RightArrow: "→", kVK_UpArrow: "↑", kVK_DownArrow: "↓"
    ]

    private static let reservedByMacOS: [(keyCode: Int, modifiers: Int)] = [
        (kVK_Space, cmdKey),
        (kVK_Space, controlKey),
        (kVK_Tab, cmdKey),
        (kVK_ANSI_Q, cmdKey)
    ]

    static func from(event: NSEvent) -> Shortcut {
        let keyCode = Int(event.keyCode)
        let modifiers = event.modifierFlags.carbonModifiers
        let label = functionKeyLabels[keyCode]
            ?? namedKeyLabels[keyCode]
            ?? (event.charactersIgnoringModifiers ?? "?").uppercased()
        return Shortcut(keyCode: keyCode, modifiers: modifiers, keyLabel: label)
    }

    var isFunctionKey: Bool { Self.functionKeyLabels[keyCode] != nil }

    var validationMessage: String? {
        let hasStrongModifier = modifiers & (controlKey | optionKey | cmdKey) != 0
        guard hasStrongModifier || isFunctionKey else {
            return "En az bir ⌃ ⌥ ⌘ tuşu ile birlikte bas (veya F tuşu kullan)"
        }
        let isReserved = Self.reservedByMacOS.contains { $0.keyCode == keyCode && $0.modifiers == modifiers }
        guard !isReserved else { return "\(displayString) macOS tarafından kullanılıyor, başka bir tuş dene" }
        return nil
    }
}

extension NSEvent.ModifierFlags {
    var carbonModifiers: Int {
        var result = 0
        if contains(.control) { result |= controlKey }
        if contains(.option) { result |= optionKey }
        if contains(.shift) { result |= shiftKey }
        if contains(.command) { result |= cmdKey }
        return result
    }
}

enum ShortcutStore {
    private static let defaultsKey = "dictation.shortcut"

    static func load() -> Shortcut {
        guard
            let data = UserDefaults.standard.data(forKey: defaultsKey),
            let shortcut = try? JSONDecoder().decode(Shortcut.self, from: data)
        else { return .standard }
        return shortcut
    }

    static func save(_ shortcut: Shortcut) {
        guard let data = try? JSONEncoder().encode(shortcut) else { return }
        UserDefaults.standard.set(data, forKey: defaultsKey)
    }
}
