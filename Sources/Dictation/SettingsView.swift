import DictationKit
import SwiftUI

enum SettingsTab: Hashable {
    case general
    case vocabulary
    case history
    case models
}

enum SettingsMetrics {
    static let windowWidth: CGFloat = 640
    static let windowHeight: CGFloat = 790
    static let cornerRadius: CGFloat = 8
    static let shortcutHorizontalPadding: CGFloat = 14
    static let shortcutVerticalPadding: CGFloat = 7
    static let rowSpacing: CGFloat = 12
    static let progressWidth: CGFloat = 110
    static let headerPadding: CGFloat = 16
    static let cardPadding: CGFloat = 12
    static let cardRadius: CGFloat = 10
    static let cardSpacing: CGFloat = 8
}

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var modelManager: ModelManager
    @ObservedObject var history: HistoryStore
    @State private var tab: SettingsTab

    init(settings: SettingsStore, modelManager: ModelManager, history: HistoryStore, initialTab: SettingsTab = .general) {
        self.settings = settings
        self.modelManager = modelManager
        self.history = history
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        TabView(selection: $tab) {
            GeneralSettingsView(settings: settings)
                .tabItem { Label(L10n.tabGeneral, systemImage: "gearshape") }
                .tag(SettingsTab.general)
            VocabularySettingsView(settings: settings)
                .tabItem { Label(L10n.tabVocabulary, systemImage: "character.book.closed") }
                .tag(SettingsTab.vocabulary)
            HistorySettingsView(history: history)
                .tabItem { Label(L10n.tabHistory, systemImage: "clock") }
                .tag(SettingsTab.history)
            ModelsSettingsView(modelManager: modelManager)
                .tabItem { Label(L10n.tabModels, systemImage: "cpu") }
                .tag(SettingsTab.models)
        }
        .id(settings.interfaceLanguage)
        .frame(width: SettingsMetrics.windowWidth, height: SettingsMetrics.windowHeight)
    }
}

struct SectionFooter: View {
    let text: String

    var body: some View {
        Text(text)
            .frame(maxWidth: .infinity, alignment: .leading)
            .multilineTextAlignment(.leading)
            .font(.callout)
            .foregroundStyle(.secondary)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            shortcutSection
            languageSection
            appearanceSection
            permissionsSection
            pasteSection
            appSection
        }
        .formStyle(.grouped)
    }

    private var shortcutSection: some View {
        Section {
            LabeledContent(L10n.recordShortcut) {
                HStack(spacing: SettingsMetrics.rowSpacing) {
                    Text(settings.shortcutText)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .padding(.horizontal, SettingsMetrics.shortcutHorizontalPadding)
                        .padding(.vertical, SettingsMetrics.shortcutVerticalPadding)
                        .background(RoundedRectangle(cornerRadius: SettingsMetrics.cornerRadius).fill(.quaternary))
                    Button(L10n.change) { settings.onChangeShortcut?() }
                }
            }
        } header: {
            Text(L10n.sectionShortcut)
        } footer: {
            SectionFooter(text: L10n.shortcutFooter)
        }
    }

    private var languageSection: some View {
        Section {
            Picker(L10n.speechLanguagePicker, selection: $settings.language) {
                ForEach(DictationLanguage.allCases, id: \.self) { language in
                    Text(language.menuTitle).tag(language)
                }
            }
            Picker(L10n.microphone, selection: $settings.microphoneUID) {
                Text(L10n.microphoneSystemDefault).tag(String?.none)
                ForEach(settings.microphones) { device in
                    Text(device.name).tag(String?.some(device.id))
                }
                if let uid = settings.microphoneUID, !settings.microphones.contains(where: { $0.id == uid }) {
                    Text(L10n.microphoneDisconnected).tag(String?.some(uid))
                }
            }
            Toggle(L10n.voiceCommands, isOn: $settings.areVoiceCommandsEnabled)
        } header: {
            Text(L10n.sectionSpeechLanguage)
        } footer: {
            SectionFooter(text: L10n.speechLanguageHelp + "\n" + L10n.voiceCommandsHelp)
        }
    }

    private var appearanceSection: some View {
        Section {
            Picker(L10n.interfaceLanguagePicker, selection: $settings.interfaceLanguage) {
                ForEach(AppLanguage.allCases, id: \.self) { language in
                    Text(language.displayName).tag(language)
                }
            }
            Picker(L10n.themePicker, selection: $settings.appearance) {
                ForEach(AppearanceMode.allCases, id: \.self) { mode in
                    Label(mode.title, systemImage: mode.symbolName).tag(mode)
                }
            }
            .pickerStyle(.segmented)
        } header: {
            Text(L10n.sectionAppearance)
        }
    }

    private var permissionsSection: some View {
        Section {
            PermissionRow(
                title: L10n.microphone,
                isGranted: settings.microphoneStatus == .authorized,
                grantedText: L10n.permissionGranted,
                missingText: settings.microphoneStatus == .notDetermined ? L10n.permissionNotAsked : L10n.permissionMissing,
                actionTitle: L10n.openSystemSettings,
                action: settings.openMicrophoneSettings
            )
            PermissionRow(
                title: L10n.accessibilityOptional,
                isGranted: settings.isAccessibilityGranted,
                grantedText: L10n.permissionGranted,
                missingText: L10n.permissionMissing,
                actionTitle: L10n.grantPermission,
                action: settings.requestAccessibility
            )
        } header: {
            Text(L10n.sectionPermissions)
        } footer: {
            SectionFooter(text: L10n.permissionsFooter)
        }
    }

    private var pasteSection: some View {
        Section {
            Toggle(L10n.autoPasteToggle, isOn: Binding(
                get: { settings.isAutoPasteEnabled && settings.isAccessibilityGranted },
                set: { settings.isAutoPasteEnabled = $0 }
            ))
            .disabled(!settings.isAccessibilityGranted)
            Toggle(L10n.restoreClipboard, isOn: $settings.isClipboardRestoreEnabled)
                .disabled(!settings.shouldAutoPaste)
        } header: {
            Text(L10n.sectionPaste)
        } footer: {
            SectionFooter(text: pasteFooter)
        }
    }

    private var pasteFooter: String {
        if settings.isAccessibilityGranted {
            return L10n.pasteFooterGranted
        }
        return L10n.pasteFooterMissing
    }

    private var appSection: some View {
        Section {
            Toggle(L10n.launchAtLogin, isOn: Binding(
                get: { settings.isLaunchAtLoginEnabled },
                set: { settings.setLaunchAtLogin($0) }
            ))
            if let error = settings.launchAtLoginError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            Toggle(L10n.showInMenuBar, isOn: $settings.isMenuBarIconVisible)
            LabeledContent(L10n.quitApp) {
                Button(L10n.quitSpeakeasy) { NSApplication.shared.terminate(nil) }
            }
        } header: {
            Text(L10n.sectionApp)
        } footer: {
            if !settings.isMenuBarIconVisible {
                SectionFooter(text: L10n.iconHiddenFooter)
            }
        }
    }
}

struct PermissionRow: View {
    let title: String
    let isGranted: Bool
    let grantedText: String
    let missingText: String
    let actionTitle: String
    let action: () -> Void

    var body: some View {
        LabeledContent(title) {
            HStack(spacing: SettingsMetrics.rowSpacing) {
                Label(isGranted ? grantedText : missingText, systemImage: isGranted ? "checkmark.circle.fill" : "minus.circle")
                    .foregroundStyle(isGranted ? Color.green : Color.secondary)
                if !isGranted {
                    Button(actionTitle, action: action)
                }
            }
        }
    }
}

struct ModelsSettingsView: View {
    @ObservedObject var modelManager: ModelManager

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                LazyVStack(spacing: SettingsMetrics.cardSpacing) {
                    ForEach(ModelCatalog.models) { model in
                        ModelRowView(model: model, manager: modelManager)
                    }
                }
                .padding(SettingsMetrics.headerPadding)
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text(L10n.activeModel(modelManager.activeModelTitle))
                    .font(.headline)
                Text(L10n.diskUsage(ByteFormat.string(modelManager.diskUsageBytes)))
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button(L10n.openFolder) { ModelFolder.reveal() }
        }
        .padding(SettingsMetrics.headerPadding)
    }
}

enum ByteFormat {
    static func string(_ bytes: Int64) -> String {
        ByteCountFormatter.string(fromByteCount: bytes, countStyle: .file)
    }
}

enum ModelFolder {
    static func reveal() {
        let url = AppPaths.modelsDirectory
        try? FileManager.default.createDirectory(at: url, withIntermediateDirectories: true)
        NSWorkspace.shared.open(url)
    }
}
