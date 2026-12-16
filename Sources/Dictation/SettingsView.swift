import DictationKit
import SwiftUI

enum SettingsTab: Hashable {
    case general
    case models
}

enum SettingsMetrics {
    static let windowWidth: CGFloat = 640
    static let windowHeight: CGFloat = 700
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
                .tabItem { Label("Genel", systemImage: "gearshape") }
                .tag(SettingsTab.general)
            ModelsSettingsView(modelManager: modelManager)
                .tabItem { Label("Modeller", systemImage: "cpu") }
                .tag(SettingsTab.models)
        }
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
            permissionsSection
            pasteSection
            appSection
        }
        .formStyle(.grouped)
    }

    private var shortcutSection: some View {
        Section {
            LabeledContent("Kayıt kısayolu") {
                HStack(spacing: SettingsMetrics.rowSpacing) {
                    Text(settings.shortcutText)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .padding(.horizontal, SettingsMetrics.shortcutHorizontalPadding)
                        .padding(.vertical, SettingsMetrics.shortcutVerticalPadding)
                        .background(RoundedRectangle(cornerRadius: SettingsMetrics.cornerRadius).fill(.quaternary))
                    Button("Değiştir…") { settings.onChangeShortcut?() }
                }
            }
        } header: {
            Text("Kısayol")
        } footer: {
            SectionFooter(text: "Basılı tut, konuş, bırak. Kısa dokunursan kayıt açık kalır, bir daha basınca durur.")
        }
    }

    private var languageSection: some View {
        Section {
            Picker("Konuşma dili", selection: $settings.language) {
                ForEach(DictationLanguage.allCases, id: \.self) { language in
                    Text(language.menuTitle).tag(language)
                }
            }
        } header: {
            Text("Dil")
        } footer: {
            SectionFooter(text: "Türkçe seçiliyken İngilizce teknik terimler de tanınır. Otomatik algılama, aynı cümlede dil karışınca şaşabilir.")
        }
    }

    private var permissionsSection: some View {
        Section {
            PermissionRow(
                title: "Mikrofon",
                isGranted: settings.microphoneStatus == .authorized,
                grantedText: "Verildi",
                missingText: settings.microphoneStatus == .notDetermined ? "Henüz sorulmadı" : "Verilmedi",
                actionTitle: "Sistem Ayarları'nı aç…",
                action: settings.openMicrophoneSettings
            )
            PermissionRow(
                title: "Erişebilirlik (isteğe bağlı)",
                isGranted: settings.isAccessibilityGranted,
                grantedText: "Verildi",
                missingText: "Verilmedi",
                actionTitle: "İzin ver…",
                action: settings.requestAccessibility
            )
        } header: {
            Text("İzinler")
        } footer: {
            SectionFooter(text: "Mikrofon kayıt için gerekli. Erişebilirlik yalnızca doğrudan yapıştırma içindir.")
        }
    }

    private var pasteSection: some View {
        Section {
            Toggle("Odaktaki alana doğrudan yapıştır", isOn: Binding(
                get: { settings.isAutoPasteEnabled && settings.isAccessibilityGranted },
                set: { settings.isAutoPasteEnabled = $0 }
            ))
            .disabled(!settings.isAccessibilityGranted)
        } header: {
            Text("Yapıştırma")
        } footer: {
            SectionFooter(text: pasteFooter)
        }
    }

    private var pasteFooter: String {
        if settings.isAccessibilityGranted {
            return "Metin imlecin olduğu yere yapıştırılır, pano da güncellenir. Kapatırsan sadece panoya kopyalanır."
        }
        return "Erişebilirlik izni verilene kadar metin sadece panoya kopyalanır; Cmd+V ile yapıştırırsın."
    }

    private var appSection: some View {
        Section {
            Toggle("Oturum açınca otomatik başlat", isOn: Binding(
                get: { settings.isLaunchAtLoginEnabled },
                set: { settings.setLaunchAtLogin($0) }
            ))
            if let error = settings.launchAtLoginError {
                Text(error)
                    .font(.callout)
                    .foregroundStyle(.red)
            }
            Toggle("Menü çubuğunda göster", isOn: $settings.isMenuBarIconVisible)
            LabeledContent("Uygulamayı kapat") {
                Button("Speakeasy'den çık") { NSApplication.shared.terminate(nil) }
            }
        } header: {
            Text("Uygulama")
        } footer: {
            if !settings.isMenuBarIconVisible {
                SectionFooter(text: "Simge gizliyken kısayol çalışmaya devam eder. Ayarlara dönmek için Speakeasy'yi Finder veya Spotlight'tan yeniden aç.")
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
            List(ModelCatalog.models) { model in
                ModelRowView(model: model, manager: modelManager)
            }
            .listStyle(.inset)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Aktif model: \(modelManager.activeModelTitle)")
                    .font(.headline)
                Text("Diskte toplam \(ByteFormat.string(modelManager.diskUsageBytes)) · Modeller cihazda çalışır, ses dışarı gönderilmez.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Button("Klasörü aç") { ModelFolder.reveal() }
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
