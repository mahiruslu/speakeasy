import AppKit
import Carbon.HIToolbox
import Combine
import DictationKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private static let historyMenuCount = 10
    private static let historyTitleLength = 60

    private let settings: SettingsStore
    private let modelManager = ModelManager()
    private let history = HistoryStore()
    private let controller: DictationController
    private let settingsWindow: SettingsWindowController
    private let hotKey = HotKey(identifier: 1)
    /// Escape is claimed only while there is something to cancel. The second one covers a held shortcut modifier.
    private let escapeKeys = [HotKey(identifier: 2), HotKey(identifier: 3)]
    private let hud = RecordingHUD()
    private let recorder = ShortcutRecorder()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let statusLine = NSMenuItem(title: L10n.starting, action: nil, keyEquivalent: "")
    private let shortcutHint = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let menu = NSMenu()
    private var languageMenu = NSMenu()
    private var historyMenu = NSMenu()
    private var shortcut = ShortcutStore.load()
    private var failedShortcut: Shortcut?
    private var languageObserver: AnyCancellable?
    private var interfaceLanguageObserver: AnyCancellable?
    private var iconVisibilityObserver: AnyCancellable?
    private var historyObserver: AnyCancellable?

    override init() {
        settings = SettingsStore(shortcut: ShortcutStore.load())
        controller = DictationController(settings: settings, modelManager: modelManager, history: history)
        settingsWindow = SettingsWindowController(settings: settings, modelManager: modelManager, history: history)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        settings.applyAppearance()
        buildMenu()
        updateIcon(for: .loading)
        controller.onStateChange = { [weak self] state in self?.handleState(state) }
        controller.onStatusText = { [weak self] text in self?.statusLine.title = text }
        settings.onChangeShortcut = { [weak self] in self?.handleChangeShortcut() }
        languageObserver = settings.$language.sink { [weak self] _ in
            DispatchQueue.main.async { self?.rebuildLanguageMenu() }
        }
        interfaceLanguageObserver = settings.$interfaceLanguage.dropFirst().sink { [weak self] _ in
            DispatchQueue.main.async { self?.buildMenu() }
        }
        iconVisibilityObserver = settings.$isMenuBarIconVisible.sink { [weak self] isVisible in
            self?.statusItem.isVisible = isVisible
        }
        historyObserver = history.$entries.sink { [weak self] _ in
            DispatchQueue.main.async { self?.rebuildHistoryMenu() }
        }
        hud.level = { [weak self] in self?.controller.level ?? 0 }
        hud.onCancel = { [weak self] in self?.controller.cancel() }
        escapeKeys.forEach { key in key.onPress = { [weak self] in self?.controller.cancel() } }
        hotKey.onPress = { [weak self] in self?.controller.hotKeyPressed() }
        hotKey.onRelease = { [weak self] in self?.controller.hotKeyReleased() }
        activate(shortcut)
        Task { await controller.start() }
    }

    func applicationDidBecomeActive(_ notification: Notification) {
        Task { await controller.retryMicrophoneAccess() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow.show()
        return false
    }

    @discardableResult
    private func activate(_ newShortcut: Shortcut) -> Bool {
        let isRegistered = hotKey.register(keyCode: newShortcut.keyCode, modifiers: newShortcut.modifiers)
        guard isRegistered else {
            failedShortcut = newShortcut
            statusLine.title = L10n.shortcutRegistrationFailed(newShortcut.displayString)
            shortcutHint.title = hintTitle
            return false
        }
        failedShortcut = nil
        shortcut = newShortcut
        shortcutHint.title = hintTitle
        settings.updateShortcut(newShortcut)
        return true
    }

    /// Model status messages replace the status line, so a failed registration stays visible here.
    private var hintTitle: String {
        if let failedShortcut { return L10n.shortcutRegistrationFailed(failedShortcut.displayString) }
        return L10n.shortcutHint(shortcut.displayString)
    }

    private func buildMenu() {
        menu.removeAllItems()
        languageMenu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())

        shortcutHint.isEnabled = false
        shortcutHint.title = hintTitle
        menu.addItem(shortcutHint)

        let languageItem = NSMenuItem(title: L10n.menuLanguage, action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu
        menu.addItem(languageItem)
        rebuildLanguageMenu()

        let copyItem = NSMenuItem(title: L10n.menuCopyLast, action: #selector(handleCopyLast), keyEquivalent: "")
        copyItem.target = self
        menu.addItem(copyItem)

        historyMenu = NSMenu()
        let historyItem = NSMenuItem(title: L10n.menuHistory, action: nil, keyEquivalent: "")
        historyItem.submenu = historyMenu
        menu.addItem(historyItem)
        rebuildHistoryMenu()

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: L10n.menuSettings, action: #selector(handleOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let microphoneItem = NSMenuItem(title: L10n.menuMicrophone, action: #selector(handleOpenMicrophoneSettings), keyEquivalent: "")
        microphoneItem.target = self
        menu.addItem(microphoneItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: L10n.menuQuit, action: #selector(handleQuit), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    private func rebuildLanguageMenu() {
        languageMenu.removeAllItems()
        for language in DictationLanguage.allCases {
            let item = NSMenuItem(title: language.menuTitle, action: #selector(handleSelectLanguage(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = language.rawValue
            item.state = language == settings.language ? .on : .off
            languageMenu.addItem(item)
        }
    }

    private func rebuildHistoryMenu() {
        historyMenu.removeAllItems()
        for entry in history.entries.prefix(Self.historyMenuCount) {
            let line = entry.text.split(whereSeparator: \.isNewline).joined(separator: " ")
            let title = line.count > Self.historyTitleLength ? line.prefix(Self.historyTitleLength) + "…" : line
            let item = NSMenuItem(title: title, action: #selector(handleCopyHistory(_:)), keyEquivalent: "")
            item.target = self
            item.representedObject = entry.text
            historyMenu.addItem(item)
        }
        if historyMenu.items.isEmpty {
            historyMenu.addItem(NSMenuItem(title: L10n.historyEmpty, action: nil, keyEquivalent: ""))
        }
    }

    private func handleState(_ state: DictationState) {
        updateIcon(for: state)
        hud.update(for: state)
        switch state {
        case .recording:
            for (key, modifiers) in zip(escapeKeys, [0, shortcut.modifiers]) {
                _ = key.register(keyCode: kVK_Escape, modifiers: modifiers)
            }
        case .transcribing: break
        case .loading, .idle, .microphoneDenied: escapeKeys.forEach { $0.unregister() }
        }
    }

    private func updateIcon(for state: DictationState) {
        statusItem.button?.image = MenuBarIcon.image(for: state)
    }

    private func handleChangeShortcut() {
        let previous = shortcut
        hotKey.unregister()
        recorder.begin(current: previous) { [weak self] result in
            guard let self else { return }
            guard let result else {
                activate(previous)
                return
            }
            guard activate(result) else {
                activate(previous)
                return
            }
            ShortcutStore.save(result)
            statusLine.title = L10n.shortcutSet(result.displayString)
        }
    }

    @objc private func handleOpenSettings() {
        settingsWindow.show()
    }

    @objc private func handleSelectLanguage(_ sender: NSMenuItem) {
        guard let raw = sender.representedObject as? String, let language = DictationLanguage(rawValue: raw) else { return }
        settings.language = language
    }

    @objc private func handleCopyLast() {
        controller.copyLastTextToPasteboard()
    }

    @objc private func handleCopyHistory(_ sender: NSMenuItem) {
        guard let text = sender.representedObject as? String else { return }
        controller.copy(text)
    }

    @objc private func handleOpenMicrophoneSettings() {
        settings.openMicrophoneSettings()
    }

    @objc private func handleQuit() {
        NSApplication.shared.terminate(nil)
    }
}
