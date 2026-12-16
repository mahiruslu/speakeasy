import AppKit
import SwiftUI

@MainActor
final class SettingsWindowController {
    private let settings: SettingsStore
    private let modelManager: ModelManager
    private var window: NSWindow?

    init(settings: SettingsStore, modelManager: ModelManager) {
        self.settings = settings
        self.modelManager = modelManager
    }

    func show() {
        let target = window ?? makeWindow()
        window = target
        modelManager.refresh()
        settings.refreshPermissionStatus()
        NSApp.activate()
        target.makeKeyAndOrderFront(nil)
    }

    private func makeWindow() -> NSWindow {
        let hosting = NSHostingController(rootView: SettingsView(settings: settings, modelManager: modelManager))
        let newWindow = NSWindow(contentViewController: hosting)
        newWindow.title = "Speakeasy Ayarları"
        newWindow.styleMask = [.titled, .closable, .miniaturizable]
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        return newWindow
    }
}
