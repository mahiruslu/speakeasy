import AppKit
import SwiftUI

/// Borderless, blurred panels at the bottom of the screen that never take focus.
@MainActor
enum FloatingPanel {
    static func make<Content: View>(content: Content) -> NSPanel {
        let hostingView = NSHostingView(rootView: content)
        let size = hostingView.fittingSize
        hostingView.frame = NSRect(origin: .zero, size: size)
        let panel = NSPanel(
            contentRect: NSRect(origin: .zero, size: size),
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false
        )
        panel.contentView = blurContainer(wrapping: hostingView, size: size)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.hidesOnDeactivate = false
        panel.isReleasedWhenClosed = false
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.setFrameOrigin(origin(for: size))
        return panel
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
