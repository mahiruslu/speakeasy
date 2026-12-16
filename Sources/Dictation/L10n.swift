import DictationKit
import Foundation

/// All user-facing strings of the app, Turkish and English. Reads `AppLanguage.current` at call time.
enum L10n {
    private static func t(_ turkish: String, _ english: String) -> String {
        AppLanguage.pick(turkish, english)
    }

    // MARK: Menu
    static var starting: String { t("Başlatılıyor", "Starting") }
    static var menuLanguage: String { t("Dil", "Language") }
    static var menuCopyLast: String { t("Son metni tekrar kopyala", "Copy last text again") }
    static var menuSettings: String { t("Ayarlar…", "Settings…") }
    static var menuMicrophone: String { t("Mikrofon izin ayarları", "Microphone permission settings") }
    static var menuQuit: String { t("Çıkış", "Quit") }
    static func shortcutHint(_ shortcut: String) -> String {
        t("Kısayol: \(shortcut)  (basılı tut, bırakınca yazıya çevirir)", "Shortcut: \(shortcut)  (hold, release to transcribe)")
    }

    // MARK: Status
    static func shortcutRegistrationFailed(_ shortcut: String) -> String {
        t("\(shortcut) kaydedilemedi, başka bir uygulama kullanıyor olabilir", "Could not register \(shortcut), another app may be using it")
    }
    static func shortcutSet(_ shortcut: String) -> String {
        t("Kısayol \(shortcut) olarak ayarlandı", "Shortcut set to \(shortcut)")
    }
    static var microphoneDenied: String { t("Mikrofon izni yok", "No microphone permission") }
    static var modelNotReady: String { t("Model henüz hazır değil", "Model is not ready yet") }
    static func recordingFailed(_ reason: String) -> String { t("Kayıt başlatılamadı: \(reason)", "Could not start recording: \(reason)") }
    static var listening: String { t("Dinleniyor", "Listening") }
    static var transcribing: String { t("Yazıya çevriliyor", "Transcribing") }
    static var noSpeech: String { t("Ses algılanmadı", "No speech detected") }
    static var pasted: String { t("Yapıştırıldı", "Pasted") }
    static var copiedPressPaste: String { t("Panoya kopyalandı, Cmd+V yap", "Copied to clipboard, press Cmd+V") }
    static func error(_ reason: String) -> String { t("Hata: \(reason)", "Error: \(reason)") }
    static var modelDownloading: String { t("Model indiriliyor", "Downloading model") }
    static var modelDownloadFailed: String { t("Model indirilemedi", "Model download failed") }
    static func modelDownloading(percent: Double) -> String {
        String(format: t("Model indiriliyor %%%.0f", "Downloading model %.0f%%"), percent)
    }
    static var modelPreparing: String { t("Model hazırlanıyor (ilk açılış birkaç dakika sürebilir)", "Preparing model (first launch may take a few minutes)") }
    static var ready: String { t("Hazır", "Ready") }
    static func modelLoadFailed(_ reason: String) -> String { t("Model yüklenemedi: \(reason)", "Could not load model: \(reason)") }

    static func percent(_ value: Double) -> String { String(format: t("%%%.0f", "%.0f%%"), value) }

    // MARK: Toast
    static var toastCopiedAgain: String { t("Tekrar kopyalandı", "Copied again") }
    static var toastClose: String { t("Kapat", "Close") }
    static var toastPasted: String { t("Yapıştırıldı", "Pasted") }
    static var toastCopied: String { t("Kopyalandı · Cmd+V ile yapıştır", "Copied · paste with Cmd+V") }

    // MARK: Shortcut
    static var recorderTitle: String { t("Yeni kısayola bas", "Press the new shortcut") }
    static func recorderHint(_ current: String) -> String { t("Şu anki: \(current)   ·   Esc: vazgeç", "Current: \(current)   ·   Esc: cancel") }
    static var recorderWindowTitle: String { t("Kısayolu değiştir", "Change shortcut") }
    static var shortcutNeedsModifier: String { t("En az bir ⌃ ⌥ ⌘ tuşu ile birlikte bas (veya F tuşu kullan)", "Hold at least one of ⌃ ⌥ ⌘ (or use an F key)") }
    static func shortcutReserved(_ shortcut: String) -> String { t("\(shortcut) macOS tarafından kullanılıyor, başka bir tuş dene", "\(shortcut) is used by macOS, try another key") }

    // MARK: Settings
    static var settingsWindowTitle: String { t("Speakeasy Ayarları", "Speakeasy Settings") }
    static var tabGeneral: String { t("Genel", "General") }
    static var tabModels: String { t("Modeller", "Models") }

    static var recordShortcut: String { t("Kayıt kısayolu", "Record shortcut") }
    static var sectionShortcut: String { t("Kısayol", "Shortcut") }
    static var change: String { t("Değiştir…", "Change…") }
    static var shortcutFooter: String {
        t("Basılı tut, konuş, bırak. Kısa dokunursan kayıt açık kalır, bir daha basınca durur.",
          "Hold, speak, release. A short tap keeps recording on until you press again.")
    }

    static var sectionSpeechLanguage: String { t("Dil", "Language") }
    static var speechLanguagePicker: String { t("Konuşma dili", "Speech language") }
    static var speechLanguageHelp: String {
        t("Türkçe seçiliyken İngilizce teknik terimler de tanınır. Otomatik algılama, aynı cümlede dil karışınca şaşabilir.",
          "With Turkish selected, English technical terms are recognized too. Auto-detect can get confused when languages mix in one sentence.")
    }

    static var sectionAppearance: String { t("Görünüm", "Appearance") }
    static var interfaceLanguagePicker: String { t("Arayüz dili", "Interface language") }
    static var themePicker: String { t("Tema", "Theme") }

    static var sectionPermissions: String { t("İzinler", "Permissions") }
    static var microphone: String { t("Mikrofon", "Microphone") }
    static var accessibilityOptional: String { t("Erişebilirlik (isteğe bağlı)", "Accessibility (optional)") }
    static var permissionGranted: String { t("Verildi", "Granted") }
    static var permissionMissing: String { t("Verilmedi", "Not granted") }
    static var permissionNotAsked: String { t("Henüz sorulmadı", "Not asked yet") }
    static var openSystemSettings: String { t("Sistem Ayarları'nı aç…", "Open System Settings…") }
    static var grantPermission: String { t("İzin ver…", "Grant…") }
    static var permissionsFooter: String {
        t("Mikrofon kayıt için gerekli. Erişebilirlik yalnızca doğrudan yapıştırma içindir.",
          "Microphone is required for recording. Accessibility is only for direct pasting.")
    }

    static var sectionPaste: String { t("Yapıştırma", "Pasting") }
    static var autoPasteToggle: String { t("Odaktaki alana doğrudan yapıştır", "Paste directly into the focused field") }
    static var pasteFooterGranted: String {
        t("Metin imlecin olduğu yere yapıştırılır, pano da güncellenir. Kapatırsan sadece panoya kopyalanır.",
          "The text is pasted at the cursor and the clipboard is updated too. If you turn it off, the text is only copied.")
    }
    static var pasteFooterMissing: String {
        t("Erişebilirlik izni verilene kadar metin sadece panoya kopyalanır; Cmd+V ile yapıştırırsın.",
          "Until Accessibility permission is granted the text is only copied; paste it with Cmd+V.")
    }

    static var sectionApp: String { t("Uygulama", "App") }
    static var launchAtLogin: String { t("Oturum açınca otomatik başlat", "Launch at login") }
    static var showInMenuBar: String { t("Menü çubuğunda göster", "Show in menu bar") }
    static var quitApp: String { t("Uygulamayı kapat", "Quit the app") }
    static var quitSpeakeasy: String { t("Speakeasy'den çık", "Quit Speakeasy") }
    static var iconHiddenFooter: String {
        t("Simge gizliyken kısayol çalışmaya devam eder. Ayarlara dönmek için Speakeasy'yi Finder veya Spotlight'tan yeniden aç.",
          "While the icon is hidden the shortcut keeps working. To get back to Settings, reopen Speakeasy from Finder or Spotlight.")
    }

    // MARK: Models
    static func activeModel(_ title: String) -> String { t("Aktif model: \(title)", "Active model: \(title)") }
    static func diskUsage(_ size: String) -> String {
        t("Diskte toplam \(size) · Modeller cihazda çalışır, ses dışarı gönderilmez.", "\(size) on disk · Models run on your device, audio never leaves it.")
    }
    static var openFolder: String { t("Klasörü aç", "Open folder") }
    static var recommended: String { t("Önerilen", "Recommended") }
    static var active: String { t("Aktif", "Active") }
    static var preparing: String { t("Hazırlanıyor…", "Preparing…") }
    static var cancel: String { t("İptal", "Cancel") }
    static var retry: String { t("Tekrar dene", "Retry") }
    static var use: String { t("Kullan", "Use") }
    static var resume: String { t("Devam et", "Resume") }
    static var download: String { t("İndir", "Download") }
    static var deleteModelHelp: String { t("Modeli diskten sil", "Delete model from disk") }
    static var delete: String { t("Sil", "Delete") }
    static func deleteModelTitle(_ title: String) -> String { t("\(title) silinsin mi?", "Delete \(title)?") }
    static func deleteModelMessage(size: String) -> String {
        t("\(size) disk alanı boşalır. İstersen sonra tekrar indirebilirsin.", "This frees \(size) of disk space. You can download it again later.")
    }
    static var deleteActiveModelWarning: String {
        t("Bu şu an aktif model. Silersen başka bir model seçip indirene kadar dikte çalışmaz.", "This is the active model. Until you pick and download another one, dictation won't work.")
    }
    static var noInternet: String { t("İnternet bağlantısı yok", "No internet connection") }

    // MARK: Appearance modes
    static var themeSystem: String { t("Sistem", "System") }
    static var themeLight: String { t("Açık", "Light") }
    static var themeDark: String { t("Koyu", "Dark") }
}
