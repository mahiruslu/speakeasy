import Combine
import DictationKit
import ServiceManagement

@MainActor
final class SettingsStore: ObservableObject {
    private static let languageDefaultsKey = "dictation.language"

    @Published var language: DictationLanguage {
        didSet { UserDefaults.standard.set(language.rawValue, forKey: Self.languageDefaultsKey) }
    }
    @Published private(set) var shortcutText: String
    @Published private(set) var isLaunchAtLoginEnabled: Bool
    @Published private(set) var launchAtLoginError: String?

    var onChangeShortcut: (() -> Void)?

    init(shortcut: Shortcut) {
        let stored = UserDefaults.standard.string(forKey: Self.languageDefaultsKey) ?? ""
        language = DictationLanguage(rawValue: stored) ?? .turkishEnglish
        shortcutText = shortcut.displayString
        isLaunchAtLoginEnabled = SMAppService.mainApp.status == .enabled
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
