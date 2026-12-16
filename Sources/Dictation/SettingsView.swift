import DictationKit
import SwiftUI

enum SettingsTab: Hashable {
    case general
    case models
}

enum SettingsMetrics {
    static let windowWidth: CGFloat = 640
    static let windowHeight: CGFloat = 620
    static let cornerRadius: CGFloat = 8
    static let shortcutHorizontalPadding: CGFloat = 14
    static let shortcutVerticalPadding: CGFloat = 7
    static let rowSpacing: CGFloat = 12
    static let progressWidth: CGFloat = 110
    static let headerPadding: CGFloat = 16
}

struct SettingsView: View {
    @ObservedObject var settings: SettingsStore
    @ObservedObject var modelManager: ModelManager
    @State private var tab: SettingsTab

    init(settings: SettingsStore, modelManager: ModelManager, initialTab: SettingsTab = .general) {
        self.settings = settings
        self.modelManager = modelManager
        _tab = State(initialValue: initialTab)
    }

    var body: some View {
        TabView(selection: $tab) {
            GeneralSettingsView(settings: settings)
                .tabItem { Label(L10n.tabGeneral, systemImage: "gearshape") }
                .tag(SettingsTab.general)
            ModelsSettingsView(modelManager: modelManager)
                .tabItem { Label(L10n.tabModels, systemImage: "cpu") }
                .tag(SettingsTab.models)
        }
        .id(settings.interfaceLanguage)
        .frame(width: SettingsMetrics.windowWidth, height: SettingsMetrics.windowHeight)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            Section(L10n.sectionShortcut) {
                HStack {
                    Text(settings.shortcutText)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .padding(.horizontal, SettingsMetrics.shortcutHorizontalPadding)
                        .padding(.vertical, SettingsMetrics.shortcutVerticalPadding)
                        .background(RoundedRectangle(cornerRadius: SettingsMetrics.cornerRadius).fill(.quaternary))
                    Spacer()
                    Button(L10n.change) { settings.onChangeShortcut?() }
                }
                Text(L10n.shortcutHelp)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.sectionSpeechLanguage) {
                Picker(L10n.speechLanguagePicker, selection: $settings.language) {
                    ForEach(DictationLanguage.allCases, id: \.self) { language in
                        Text(language.menuTitle).tag(language)
                    }
                }
                Text(L10n.speechLanguageHelp)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.sectionAppearance) {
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
            }

            Section(L10n.sectionPaste) {
                Toggle(L10n.autoPasteToggle, isOn: $settings.isAutoPasteEnabled)
                    .disabled(!settings.isAccessibilityGranted)
                HStack {
                    Image(systemName: settings.isAccessibilityGranted ? "checkmark.circle.fill" : "minus.circle")
                        .foregroundStyle(settings.isAccessibilityGranted ? .green : .secondary)
                    Text(settings.isAccessibilityGranted ? L10n.accessibilityGranted : L10n.accessibilityMissing)
                    Spacer()
                    if !settings.isAccessibilityGranted {
                        Button(L10n.grantPermission) { settings.requestAccessibility() }
                    }
                }
                Text(L10n.pasteHelp)
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section(L10n.sectionLaunch) {
                Toggle(L10n.launchAtLogin, isOn: Binding(
                    get: { settings.isLaunchAtLoginEnabled },
                    set: { settings.setLaunchAtLogin($0) }
                ))
                if let error = settings.launchAtLoginError {
                    Text(error)
                        .font(.callout)
                        .foregroundStyle(.red)
                }
            }
        }
        .formStyle(.grouped)
    }
}

struct ModelsSettingsView: View {
    @ObservedObject var modelManager: ModelManager

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            List(ModelCatalog.models) { model in
                ModelRowView(model: model, manager: modelManager)
            }
            .listStyle(.inset)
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
