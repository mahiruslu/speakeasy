import AppKit
import SwiftUI

@MainActor
final class ToastPresenter {
    private static let minimumDuration: TimeInterval = 2.5
    private static let maximumDuration: TimeInterval = 8
    private static let secondsPerCharacter: TimeInterval = 0.04
    private static let fadeDuration: TimeInterval = 0.2

    private var panel: NSPanel?
    private var dismissWorkItem: DispatchWorkItem?

    func show(title: String, message: String) {
        dismissWorkItem?.cancel()
        panel?.orderOut(nil)

        let hostingView = NSHostingView(rootView: ToastView(title: title, message: message))
        let size = hostingView.fittingSize
        hostingView.frame = NSRect(origin: .zero, size: size)

        let newPanel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.contentView = hostingView
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true
        newPanel.level = .statusBar
        newPanel.ignoresMouseEvents = true
        newPanel.hidesOnDeactivate = false
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        newPanel.setFrameOrigin(Self.origin(for: size))
        newPanel.alphaValue = 0
        newPanel.orderFrontRegardless()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeDuration
            newPanel.animator().alphaValue = 1
        }
        panel = newPanel

        let workItem = DispatchWorkItem { [weak self] in self?.dismiss() }
        dismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.duration(for: message), execute: workItem)
    }

    private func dismiss() {
        guard let current = panel else { return }
        NSAnimationContext.runAnimationGroup({ context in
            context.duration = Self.fadeDuration
            current.animator().alphaValue = 0
        }, completionHandler: { [weak self] in
            MainActor.assumeIsolated {
                current.orderOut(nil)
                if self?.panel === current { self?.panel = nil }
            }
        })
    }

    private static func duration(for message: String) -> TimeInterval {
        let proportional = Double(message.count) * secondsPerCharacter
        return min(max(proportional, minimumDuration), maximumDuration)
    }

    private static func origin(for size: NSSize) -> NSPoint {
        let screen = screenUnderMouse() ?? NSScreen.main
        let area = screen?.visibleFrame ?? .zero
        return NSPoint(x: area.midX - size.width / 2, y: area.minY + ToastMetrics.bottomMargin)
    }

    private static func screenUnderMouse() -> NSScreen? {
        let mouse = NSEvent.mouseLocation
        return NSScreen.screens.first { NSMouseInRect(mouse, $0.frame, false) }
    }
}
