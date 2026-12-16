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
                .tabItem { Label("Genel", systemImage: "gearshape") }
                .tag(SettingsTab.general)
            ModelsSettingsView(modelManager: modelManager)
                .tabItem { Label("Modeller", systemImage: "cpu") }
                .tag(SettingsTab.models)
        }
        .frame(width: SettingsMetrics.windowWidth, height: SettingsMetrics.windowHeight)
    }
}

struct GeneralSettingsView: View {
    @ObservedObject var settings: SettingsStore

    var body: some View {
        Form {
            Section("Kısayol") {
                HStack {
                    Text(settings.shortcutText)
                        .font(.system(.title3, design: .rounded).weight(.semibold))
                        .padding(.horizontal, SettingsMetrics.shortcutHorizontalPadding)
                        .padding(.vertical, SettingsMetrics.shortcutVerticalPadding)
                        .background(RoundedRectangle(cornerRadius: SettingsMetrics.cornerRadius).fill(.quaternary))
                    Spacer()
                    Button("Değiştir…") { settings.onChangeShortcut?() }
                }
                Text("Basılı tut, konuş, bırak. Metin panoya kopyalanır; Erişebilirlik izni verdiysen doğrudan yapıştırılır, vermediysen Cmd+V ile yapıştırırsın. Kısa dokunursan kayıt açık kalır, bir daha basınca durur.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("Dil") {
                Picker("Konuşma dili", selection: $settings.language) {
                    ForEach(DictationLanguage.allCases, id: \.self) { language in
                        Text(language.menuTitle).tag(language)
                    }
                }
                Text("Türkçe seçiliyken İngilizce teknik terimler de tanınır. Otomatik algılama, aynı cümlede dil karışınca şaşabilir.")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("Yapıştırma") {
                Toggle("Odaktaki alana doğrudan yapıştır", isOn: $settings.isAutoPasteEnabled)
                    .disabled(!settings.isAccessibilityGranted)
                HStack {
                    Image(systemName: settings.isAccessibilityGranted ? "checkmark.circle.fill" : "minus.circle")
                        .foregroundStyle(settings.isAccessibilityGranted ? .green : .secondary)
                    Text(settings.isAccessibilityGranted ? "Erişebilirlik izni verildi" : "Erişebilirlik izni yok")
                    Spacer()
                    if !settings.isAccessibilityGranted {
                        Button("İzin ver…") { settings.requestAccessibility() }
                    }
                }
                Text("İsteğe bağlı. İzin vermezsen metin sadece panoya kopyalanır ve Cmd+V ile yapıştırırsın. İzin verirsen metin, imlecin olduğu yere kendiliğinden yapıştırılır (pano da güncellenir).")
                    .font(.callout)
                    .foregroundStyle(.secondary)
            }

            Section("Başlatma") {
                Toggle("Oturum açınca otomatik başlat", isOn: Binding(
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
