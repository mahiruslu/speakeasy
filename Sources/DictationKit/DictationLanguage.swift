import Foundation

public enum DictationLanguage: String, CaseIterable, Sendable {
    case turkishEnglish = "tr-en"
    case turkish = "tr"
    case english = "en"
    case auto = "auto"

    public var menuTitle: String {
        switch self {
        case .turkishEnglish: return "Türkçe + English (otomatik)"
        case .turkish: return "Türkçe (İngilizce terimlerle)"
        case .english: return "English"
        case .auto: return "Otomatik algıla"
        }
    }

    var whisperCode: String? {
        switch self {
        case .auto, .turkishEnglish: return nil
        default: return rawValue
        }
    }
}
