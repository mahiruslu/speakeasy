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

        let hostingView = NSHostingView(rootView: ToastView(
            title: title,
            message: message,
            onClose: { [weak self] in self?.dismiss() }
        ))
        let size = hostingView.fittingSize
        hostingView.frame = NSRect(origin: .zero, size: size)
        let content: NSView = Self.blurContainer(wrapping: hostingView, size: size)

        let newPanel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        newPanel.contentView = content
        newPanel.isOpaque = false
        newPanel.backgroundColor = .clear
        newPanel.hasShadow = true
        newPanel.level = .statusBar
        newPanel.hidesOnDeactivate = false
        newPanel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        newPanel.setFrameOrigin(Self.origin(for: size))
        newPanel.alphaValue = 0
        newPanel.orderFrontRegardless()
        newPanel.invalidateShadow()
        NSAnimationContext.runAnimationGroup { context in
            context.duration = Self.fadeDuration
            newPanel.animator().alphaValue = 1
        }
        panel = newPanel

        let workItem = DispatchWorkItem { [weak self] in self?.dismiss() }
        dismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + Self.duration(for: message), execute: workItem)
    }

    /// Always-active blur behind the tinted toast. A non-activating panel never becomes key,
    /// and inactive blur renders flat gray, so the state is forced to .active.
    private static func blurContainer(wrapping view: NSView, size: NSSize) -> NSView {
        let blur = NSVisualEffectView(frame: NSRect(origin: .zero, size: size))
        blur.material = .hudWindow
        blur.blendingMode = .behindWindow
        blur.state = .active
        blur.maskImage = roundedMask(radius: ToastMetrics.cornerRadius)
        view.frame = blur.bounds
        view.autoresizingMask = [.width, .height]
        blur.addSubview(view)
        return blur
    }

    /// Behind-window blur is drawn by the window server, so only maskImage clips it to the rounded shape.
    private static func roundedMask(radius: CGFloat) -> NSImage {
        let edge = radius * 2 + 1
        let image = NSImage(size: NSSize(width: edge, height: edge), flipped: false) { rect in
            NSColor.black.setFill()
            NSBezierPath(roundedRect: rect, xRadius: radius, yRadius: radius).fill()
            return true
        }
        image.capInsets = NSEdgeInsets(top: radius, left: radius, bottom: radius, right: radius)
        image.resizingMode = .stretch
        return image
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
