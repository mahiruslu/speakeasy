import AppKit
import Combine
import SwiftUI

@MainActor
final class SettingsWindowController {
    private let settings: SettingsStore
    private let modelManager: ModelManager
    private var window: NSWindow?
    private var languageObserver: AnyCancellable?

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
        newWindow.title = L10n.settingsWindowTitle
        languageObserver = settings.$interfaceLanguage.dropFirst().sink { [weak newWindow] _ in
            DispatchQueue.main.async { newWindow?.title = L10n.settingsWindowTitle }
        }
        newWindow.styleMask = [.titled, .closable, .miniaturizable]
        newWindow.isReleasedWhenClosed = false
        newWindow.center()
        return newWindow
    }
}
