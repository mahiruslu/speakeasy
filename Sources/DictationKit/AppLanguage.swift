import Foundation

/// Interface language of the app (not the spoken dictation language).
public enum AppLanguage: String, CaseIterable, Sendable {
    case turkish = "tr"
    case english = "en"

    private static let defaultsKey = "dictation.interfaceLanguage"

    public static var current: AppLanguage {
        get {
            if let stored = UserDefaults.standard.string(forKey: defaultsKey), let language = AppLanguage(rawValue: stored) {
                return language
            }
            let preferred = Locale.preferredLanguages.first ?? ""
            return preferred.hasPrefix("tr") ? .turkish : .english
        }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: defaultsKey) }
    }

    public var displayName: String {
        switch self {
        case .turkish: return "Türkçe"
        case .english: return "English"
        }
    }

    public static func pick(_ turkish: String, _ english: String) -> String {
        current == .turkish ? turkish : english
    }
}

public struct LocalizedText: Hashable, Sendable {
    public let turkish: String
    public let english: String

    public init(tr turkish: String, en english: String) {
        self.turkish = turkish
        self.english = english
    }

    public var text: String { AppLanguage.pick(turkish, english) }
}
