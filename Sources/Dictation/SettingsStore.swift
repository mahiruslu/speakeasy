import AppKit
import Combine
import DictationKit
import ServiceManagement

@MainActor
final class SettingsStore: ObservableObject {
    private static let languageDefaultsKey = "dictation.language"
    private static let autoPasteDefaultsKey = "dictation.autoPaste"

    @Published var language: DictationLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Self.languageDefaultsKey) }
    }
    @Published var isAutoPasteEnabled: Bool {
        didSet { UserDefaults.standard.set(isAutoPasteEnabled, forKey: Self.autoPasteDefaultsKey) }
    }
    @Published private(set) var isAccessibilityGranted = AccessibilityPermission.isGranted
    @Published private(set) var shortcutText: String
    @Published private(set) var isLaunchAtLoginEnabled: Bool
    @Published private(set) var launchAtLoginError: String?

    var onChangeShortcut: (() -> Void)?

    var shouldAutoPaste: Bool { isAutoPasteEnabled && AccessibilityPermission.isGranted }

    private var activationObserver: NSObjectProtocol?

    init(shortcut: Shortcut) {
        let stored = UserDefaults.standard.string(forKey: Self.languageDefaultsKey) ?? ""
        language = DictationLanguage(rawValue: stored) ?? .turkishEnglish
        shortcutText = shortcut.displayString
        isLaunchAtLoginEnabled = SMAppService.mainApp.status == .enabled
        isAutoPasteEnabled = UserDefaults.standard.object(forKey: Self.autoPasteDefaultsKey) as? Bool ?? true
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshAccessibilityStatus() }
        }
    }

    func refreshAccessibilityStatus() {
        isAccessibilityGranted = AccessibilityPermission.isGranted
    }

    func requestAccessibility() {
        AccessibilityPermission.requestPrompt()
        refreshAccessibilityStatus()
    }

    func updateShortcut(_ shortcut: Shortcut) {
        shortcutText = shortcut.displayString
    }

    func setLaunchAtLogin(_ isEnabled: Bool) {
        do {
            if isEnabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            launchAtLoginError = nil
        } catch {
            launchAtLoginError = error.localizedDescription
        }
        isLaunchAtLoginEnabled = SMAppService.mainApp.status == .enabled
    }
}
