import Foundation

public struct WhisperModel: Identifiable, Hashable, Sendable {
    public let variant: String
    public let title: LocalizedText
    public let summary: LocalizedText
    public let sizeBytes: Int64
    public let isRecommended: Bool

    public var id: String { variant }
    var repositoryFolderName: String { "openai_whisper-\(variant)" }
}

public enum ModelCatalog {
    public static let defaultVariant = "large-v3-v20240930_turbo_632MB"

    public static let models: [WhisperModel] = [
        WhisperModel(
            variant: "large-v3-v20240930_turbo_632MB",
            title: LocalizedText(tr: "Large v3 Turbo (sıkıştırılmış)", en: "Large v3 Turbo (compressed)"),
            summary: LocalizedText(
                tr: "Önerilen. Hızlı ve yüksek doğruluk, Türkçe cümlede İngilizce terimleri de iyi yakalar.",
                en: "Recommended. Fast and highly accurate, and it also catches English terms inside Turkish sentences."
            ),
            sizeBytes: 645_668_913,
            isRecommended: true
        ),
        WhisperModel(
            variant: "large-v3-v20240930_turbo",
            title: LocalizedText(tr: "Large v3 Turbo (tam)", en: "Large v3 Turbo (full)"),
            summary: LocalizedText(
                tr: "Sıkıştırılmamış sürüm. Daha fazla yer kaplar, doğruluk biraz daha yüksek olabilir.",
                en: "Uncompressed version. Takes more space, accuracy may be slightly higher."
            ),
            sizeBytes: 1_638_464_446,
            isRecommended: false
        ),
        WhisperModel(
            variant: "large-v3-v20240930_626MB",
            title: LocalizedText(tr: "Large v3 Turbo (sıkıştırılmış, temel derleme)", en: "Large v3 Turbo (compressed, basic build)"),
            summary: LocalizedText(
                tr: "Önerilen modelle aynı Whisper Turbo ağı, hız için optimize edilmemiş derleme.",
                en: "The same Whisper Turbo network as the recommended model, in a build that is not optimized for speed."
            ),
            sizeBytes: 626_718_238,
            isRecommended: false
        ),
        WhisperModel(
            variant: "large-v3-v20240930",
            title: LocalizedText(tr: "Large v3 Turbo (tam, temel derleme)", en: "Large v3 Turbo (full, basic build)"),
            summary: LocalizedText(
                tr: "Sıkıştırılmamış Turbo'nun hız için optimize edilmemiş derlemesi. Üstteki tam sürümü tercih et.",
                en: "The uncompressed Turbo in a build that is not optimized for speed. Prefer the full version above."
            ),
            sizeBytes: 1_619_531_263,
            isRecommended: false
        ),
        WhisperModel(
            variant: "medium",
            title: LocalizedText(tr: "Medium", en: "Medium"),
            summary: LocalizedText(
                tr: "Orta sınıf. Large modellerden hızlı, ama Türkçede genelde onlardan geride.",
                en: "Mid-range. Faster than the Large models, but usually behind them in Turkish."
            ),
            sizeBytes: 1_529_654_233,
            isRecommended: false
        ),
        WhisperModel(
            variant: "small",
            title: LocalizedText(tr: "Small", en: "Small"),
            summary: LocalizedText(
                tr: "Hafif ve hızlı. Basit, net konuşma için yeterli olabilir.",
                en: "Light and fast. May be enough for simple, clear speech."
            ),
            sizeBytes: 486_487_465,
            isRecommended: false
        ),
        WhisperModel(
            variant: "small_216MB",
            title: LocalizedText(tr: "Small (sıkıştırılmış)", en: "Small (compressed)"),
            summary: LocalizedText(
                tr: "Small'un küçültülmüş hali. Düşük disk ve bellek için.",
                en: "A shrunk version of Small. For low disk and memory use."
            ),
            sizeBytes: 217_350_763,
            isRecommended: false
        ),
        WhisperModel(
            variant: "base",
            title: LocalizedText(tr: "Base", en: "Base"),
            summary: LocalizedText(
                tr: "Çok hızlı, Türkçede doğruluğu düşük. Deneme amaçlı.",
                en: "Very fast, low accuracy in Turkish. For experiments only."
            ),
            sizeBytes: 146_719_453,
            isRecommended: false
        ),
        WhisperModel(
            variant: "tiny",
            title: LocalizedText(tr: "Tiny", en: "Tiny"),
            summary: LocalizedText(
                tr: "En küçük ve en hızlı, Türkçe için yetersiz. Sadece deneme amaçlı.",
                en: "Smallest and fastest, not good enough for Turkish. For experiments only."
            ),
            sizeBytes: 76_635_397,
            isRecommended: false
        )
    ]

    public static func model(for variant: String) -> WhisperModel? {
        models.first { $0.variant == variant }
    }
}
