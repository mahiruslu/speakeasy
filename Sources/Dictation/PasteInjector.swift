import CoreGraphics

enum PasteInjector {
    private static let vKeyCode: CGKeyCode = 9

    /// Sends Cmd+V to whichever app has focus. Requires the Accessibility permission.
    static func paste() {
        let source = CGEventSource(stateID: .combinedSessionState)
        for keyDown in [true, false] {
            let event = CGEvent(keyboardEventSource: source, virtualKey: vKeyCode, keyDown: keyDown)
            event?.flags = .maskCommand
            event?.post(tap: .cgAnnotatedSessionEventTap)
        }
    }
}
