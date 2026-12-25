import Carbon.HIToolbox
import CoreGraphics
import Foundation

@MainActor
enum PasteInjector {
    private static let fallbackKeyCode = CGKeyCode(kVK_ANSI_V)
    private static let keyCodes: Range<CGKeyCode> = 0..<128

    /// Sends Cmd+V to whichever app has focus. Requires the Accessibility permission.
    static func paste() {
        let layout = TISCopyCurrentKeyboardLayoutInputSource()?.takeRetainedValue()
        let keyCode = layout.flatMap { Self.keyCode(for: "v", in: $0) } ?? fallbackKeyCode
        let source = CGEventSource(stateID: .combinedSessionState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: keyCode, keyDown: keyDown)
            event?.flags = .maskCommand
            event?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }

    /// The physical key that produces `character` while Cmd is held. Key codes are positions, so this
    /// differs between layouts, and some layouts (Dvorak - QWERTY ⌘) switch when Cmd is down.
    static func keyCode(for character: String, in source: TISInputSource) -> CGKeyCode? {
        guard let property = TISGetInputSourceProperty(source, kTISPropertyUnicodeKeyLayoutData) else { return nil }
        let data = Unmanaged<CFData>.fromOpaque(property).takeUnretainedValue() as Data
        return data.withUnsafeBytes { bytes in
            guard let layout = bytes.bindMemory(to: UCKeyboardLayout.self).baseAddress else { return nil }
            return keyCodes.first { output(of: $0, in: layout) == character }
        }
    }

    private static func output(of keyCode: CGKeyCode, in layout: UnsafePointer<UCKeyboardLayout>) -> String? {
        var deadKeyState: UInt32 = 0
        var length = 0
        var characters = [UniChar](repeating: 0, count: 4)
        let status = UCKeyTranslate(
            layout,
            keyCode,
            UInt16(kUCKeyActionDown),
            UInt32(cmdKey >> 8),
            UInt32(LMGetKbdType()),
            OptionBits(kUCKeyTranslateNoDeadKeysMask),
            &deadKeyState,
            characters.count,
            &length,
            &characters
        )
        guard status == noErr else { return nil }
        return String(utf16CodeUnits: characters, count: length)
    }
}
