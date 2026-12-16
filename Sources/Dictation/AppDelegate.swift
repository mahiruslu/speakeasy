import AppKit
import Combine
import DictationKit

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private let settings: SettingsStore
    private let modelManager = ModelManager()
    private let controller: DictationController
    private let settingsWindow: SettingsWindowController
    private let hotKey = HotKey()
    private let recorder = ShortcutRecorder()
    private let statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
    private let statusLine = NSMenuItem(title: "Başlatılıyor", action: nil, keyEquivalent: "")
    private let shortcutHint = NSMenuItem(title: "", action: nil, keyEquivalent: "")
    private let languageMenu = NSMenu()
    private var shortcut = ShortcutStore.load()
    private var languageObserver: AnyCancellable?
    private var iconVisibilityObserver: AnyCancellable?

    override init() {
        settings = SettingsStore(shortcut: ShortcutStore.load())
        controller = DictationController(settings: settings, modelManager: modelManager)
        settingsWindow = SettingsWindowController(settings: settings, modelManager: modelManager)
        super.init()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        buildMenu()
        updateIcon(for: .loading)
        controller.onStateChange = { [weak self] state in self?.updateIcon(for: state) }
        controller.onStatusText = { [weak self] text in self?.statusLine.title = text }
        settings.onChangeShortcut = { [weak self] in self?.handleChangeShortcut() }
        languageObserver = settings.$language.sink { [weak self] _ in
            DispatchQueue.main.async { self?.rebuildLanguageMenu() }
        }
        iconVisibilityObserver = settings.$isMenuBarIconVisible.sink { [weak self] isVisible in
            self?.statusItem.isVisible = isVisible
        }
        hotKey.onPress = { [weak self] in self?.controller.hotKeyPressed() }
        hotKey.onRelease = { [weak self] in self?.controller.hotKeyReleased() }
        activate(shortcut)
        Task { await controller.start() }
    }

    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        settingsWindow.show()
        return false
    }

    @discardableResult
    private func activate(_ newShortcut: Shortcut) -> Bool {
        let isRegistered = hotKey.register(keyCode: newShortcut.keyCode, modifiers: newShortcut.modifiers)
        guard isRegistered else {
            statusLine.title = "\(newShortcut.displayString) kaydedilemedi, başka bir uygulama kullanıyor olabilir"
            return false
        }
        shortcut = newShortcut
        shortcutHint.title = hintTitle(for: newShortcut)
        settings.updateShortcut(newShortcut)
        return true
    }

    private func hintTitle(for shortcut: Shortcut) -> String {
        "Kısayol: \(shortcut.displayString)  (basılı tut, bırakınca yazıya çevirir)"
    }

    private func buildMenu() {
        let menu = NSMenu()
        statusLine.isEnabled = false
        menu.addItem(statusLine)
        menu.addItem(.separator())

        shortcutHint.isEnabled = false
        shortcutHint.title = hintTitle(for: shortcut)
        menu.addItem(shortcutHint)

        let languageItem = NSMenuItem(title: "Dil", action: nil, keyEquivalent: "")
        languageItem.submenu = languageMenu
        menu.addItem(languageItem)
        rebuildLanguageMenu()

        let copyItem = NSMenuItem(title: "Son metni tekrar kopyala", action: #selector(handleCopyLast), keyEquivalent: "")
        copyItem.target = self
        menu.addItem(copyItem)

        menu.addItem(.separator())

        let settingsItem = NSMenuItem(title: "Ayarlar…", action: #selector(handleOpenSettings), keyEquivalent: ",")
        settingsItem.target = self
        menu.addItem(settingsItem)

        let microphoneItem = NSMenuItem(title: "Mikrofon izin ayarları", action: #selector(handleOpenMicrophoneSettings), keyEquivalent: "")
        microphoneItem.target = self
        menu.addItem(microphoneItem)

        menu.addItem(.separator())
        let quitItem = NSMenuItem(title: "Çıkış", action: #selector(handleQuit), keyEquivalent: "q")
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
            statusLine.title = "Kısayol \(result.displayString) olarak ayarlandı"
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

    @objc private func handleOpenMicrophoneSettings() {
        settings.openMicrophoneSettings()
    }

    @objc private func handleQuit() {
        NSApplication.shared.terminate(nil)
    }
}
