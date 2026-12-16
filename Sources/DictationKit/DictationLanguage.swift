import Foundation

public enum DictationLanguage: String, CaseIterable, Sendable {
    case turkishEnglish = "tr-en"
    case turkish = "tr"
    case english = "en"
    case auto = "auto"

    public var menuTitle: String {
        switch self {
        case .turkishEnglish: return AppLanguage.pick("Türkçe + English (otomatik)", "Turkish + English (automatic)")
        case .turkish: return AppLanguage.pick("Türkçe (İngilizce terimlerle)", "Turkish (with English terms)")
        case .english: return "English"
        case .auto: return AppLanguage.pick("Otomatik algıla", "Auto-detect")
        }
    }

    var whisperCode: String? {
        switch self {
        case .auto, .turkishEnglish: return nil
        default: return rawValue
        }
    }
}
