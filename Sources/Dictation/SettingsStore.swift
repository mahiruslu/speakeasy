import AppKit
import AVFoundation
import Combine
import DictationKit
import ServiceManagement

@MainActor
final class SettingsStore: ObservableObject {
    private static let languageDefaultsKey = "dictation.language"
    private static let autoPasteDefaultsKey = "dictation.autoPaste"
    private static let appearanceDefaultsKey = "dictation.appearance"
    private static let menuBarIconDefaultsKey = "dictation.menuBarIconVisible"
    private static let clipboardRestoreDefaultsKey = "dictation.restoreClipboard"
    private static let voiceCommandsDefaultsKey = "dictation.voiceCommands"
    private static let microphoneDefaultsKey = "dictation.microphoneUID"
    private static let vocabularyDefaultsKey = "dictation.vocabulary"
    private static let microphoneSettingsURL = "x-apple.systempreferences:com.apple.preference.security?Privacy_Microphone"

    @Published var language: DictationLanguage {
        didSet { defaults.set(language.rawValue, forKey: Self.languageDefaultsKey) }
    }
    @Published var isAutoPasteEnabled: Bool {
        didSet { defaults.set(isAutoPasteEnabled, forKey: Self.autoPasteDefaultsKey) }
    }
    @Published var interfaceLanguage: AppLanguage {
        didSet { AppLanguage.current = interfaceLanguage }
    }
    @Published var appearance: AppearanceMode {
        didSet {
            defaults.set(appearance.rawValue, forKey: Self.appearanceDefaultsKey)
            applyAppearance()
        }
    }
    @Published var isMenuBarIconVisible: Bool {
        didSet { defaults.set(isMenuBarIconVisible, forKey: Self.menuBarIconDefaultsKey) }
    }
    @Published var isClipboardRestoreEnabled: Bool {
        didSet { defaults.set(isClipboardRestoreEnabled, forKey: Self.clipboardRestoreDefaultsKey) }
    }
    @Published var areVoiceCommandsEnabled: Bool {
        didSet { defaults.set(areVoiceCommandsEnabled, forKey: Self.voiceCommandsDefaultsKey) }
    }
    /// nil follows the system default input.
    @Published var microphoneUID: String? {
        didSet { defaults.set(microphoneUID, forKey: Self.microphoneDefaultsKey) }
    }
    @Published var vocabulary: Vocabulary {
        didSet { defaults.set(try? JSONEncoder().encode(vocabulary), forKey: Self.vocabularyDefaultsKey) }
    }
    @Published private(set) var microphones = AudioInputDevice.available()
    @Published private(set) var microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
    @Published private(set) var isAccessibilityGranted = AccessibilityPermission.isGranted
    @Published private(set) var shortcutText: String
    @Published private(set) var isLaunchAtLoginEnabled: Bool
    @Published private(set) var launchAtLoginError: String?

    var onChangeShortcut: (() -> Void)?

    var shouldAutoPaste: Bool { isAutoPasteEnabled && AccessibilityPermission.isGranted }

    private let defaults: UserDefaults
    private var activationObserver: NSObjectProtocol?

    init(shortcut: Shortcut, defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let stored = defaults.string(forKey: Self.languageDefaultsKey) ?? ""
        language = DictationLanguage(rawValue: stored) ?? .turkishEnglish
        interfaceLanguage = AppLanguage.current
        appearance = AppearanceMode(rawValue: defaults.string(forKey: Self.appearanceDefaultsKey) ?? "") ?? .system
        shortcutText = shortcut.displayString
        isLaunchAtLoginEnabled = SMAppService.mainApp.status == .enabled
        isAutoPasteEnabled = defaults.object(forKey: Self.autoPasteDefaultsKey) as? Bool ?? true
        isMenuBarIconVisible = defaults.object(forKey: Self.menuBarIconDefaultsKey) as? Bool ?? true
        isClipboardRestoreEnabled = defaults.object(forKey: Self.clipboardRestoreDefaultsKey) as? Bool ?? true
        areVoiceCommandsEnabled = defaults.object(forKey: Self.voiceCommandsDefaultsKey) as? Bool ?? true
        microphoneUID = defaults.string(forKey: Self.microphoneDefaultsKey)
        vocabulary = defaults.data(forKey: Self.vocabularyDefaultsKey)
            .flatMap { try? JSONDecoder().decode(Vocabulary.self, from: $0) } ?? .standard
        activationObserver = NotificationCenter.default.addObserver(
            forName: NSApplication.didBecomeActiveNotification, object: nil, queue: .main
        ) { [weak self] _ in
            MainActor.assumeIsolated { self?.refreshPermissionStatus() }
        }
    }

    func applyAppearance() {
        NSApplication.shared.appearance = appearance.nsAppearance
    }

    func refreshPermissionStatus() {
        isAccessibilityGranted = AccessibilityPermission.isGranted
        microphones = AudioInputDevice.available()
        microphoneStatus = AVCaptureDevice.authorizationStatus(for: .audio)
    }

    func requestAccessibility() {
        AccessibilityPermission.requestPrompt()
        refreshPermissionStatus()
    }

    func openMicrophoneSettings() {
        guard let url = URL(string: Self.microphoneSettingsURL) else { return }
        NSWorkspace.shared.open(url)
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
