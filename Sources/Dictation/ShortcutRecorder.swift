import AppKit
import Carbon.HIToolbox

@MainActor
final class ShortcutRecorder: NSObject, NSWindowDelegate {
    private static let panelSize = NSSize(width: 380, height: 150)
    private static let stackSpacing: CGFloat = 10
    private static let titleFontSize: CGFloat = 16
    private static let hintFontSize: CGFloat = 12

    private var panel: NSPanel?
    private var monitor: Any?
    private var onFinish: ((Shortcut?) -> Void)?
    private let messageLabel = NSTextField(labelWithString: "")

    func begin(current: Shortcut, onFinish: @escaping (Shortcut?) -> Void) {
        if let panel {
            NSApp.activate()
            panel.makeKeyAndOrderFront(nil)
            return
        }
        self.onFinish = onFinish
        showPanel(current: current)
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            self?.handle(event)
            return nil
        }
    }

    func windowWillClose(_ notification: Notification) {
        finish(with: nil)
    }

    private func handle(_ event: NSEvent) {
        let isEscape = Int(event.keyCode) == kVK_Escape && event.modifierFlags.carbonModifiers == 0
        guard !isEscape else {
            finish(with: nil)
            return
        }
        let candidate = Shortcut.from(event: event)
        if let message = candidate.validationMessage {
            messageLabel.stringValue = message
            return
        }
        finish(with: candidate)
    }

    private func finish(with shortcut: Shortcut?) {
        if let monitor {
            NSEvent.removeMonitor(monitor)
            self.monitor = nil
        }
        let handler = onFinish
        onFinish = nil
        panel?.delegate = nil
        panel?.close()
        panel = nil
        handler?(shortcut)
    }

    private func showPanel(current: Shortcut) {
        let title = NSTextField(labelWithString: L10n.recorderTitle)
        title.font = .boldSystemFont(ofSize: Self.titleFontSize)

        let hint = NSTextField(labelWithString: L10n.recorderHint(current.displayString))
        hint.font = .systemFont(ofSize: Self.hintFontSize)
        hint.textColor = .secondaryLabelColor

        messageLabel.font = .systemFont(ofSize: Self.hintFontSize)
        messageLabel.textColor = .systemRed

        let stack = NSStackView(views: [title, hint, messageLabel])
        stack.orientation = .vertical
        stack.alignment = .centerX
        stack.spacing = Self.stackSpacing
        stack.frame = NSRect(origin: .zero, size: Self.panelSize)
        stack.autoresizingMask = [.width, .height]

        let newPanel = NSPanel(
            contentRect: NSRect(origin: .zero, size: Self.panelSize),
            styleMask: [.titled, .closable],
            backing: .buffered,
            defer: false
        )
        newPanel.title = L10n.recorderWindowTitle
        newPanel.contentView = stack
        newPanel.level = .floating
        newPanel.isReleasedWhenClosed = false
        newPanel.delegate = self
        newPanel.center()
        NSApp.activate()
        newPanel.makeKeyAndOrderFront(nil)
        panel = newPanel
    }
}
