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

        let newPanel = FloatingPanel.make(content: ToastView(
            title: title,
            message: message,
            onClose: { [weak self] in self?.dismiss() }
        ))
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
}
