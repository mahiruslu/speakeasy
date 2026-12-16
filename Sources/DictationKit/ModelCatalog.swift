import Foundation

public struct WhisperModel: Identifiable, Hashable, Sendable {
    public let variant: String
    public let title: String
    public let summary: String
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
            title: "Large v3 Turbo (sıkıştırılmış)",
            summary: "Önerilen. Hızlı ve yüksek doğruluk, Türkçe cümlede İngilizce terimleri de iyi yakalar.",
            sizeBytes: 645_668_913,
            isRecommended: true
        ),
        WhisperModel(
            variant: "large-v3-v20240930_turbo",
            title: "Large v3 Turbo (tam)",
            summary: "Sıkıştırılmamış sürüm. Daha fazla yer kaplar, doğruluk biraz daha yüksek olabilir.",
            sizeBytes: 1_638_464_446,
            isRecommended: false
        ),
        WhisperModel(
            variant: "large-v3-v20240930_626MB",
            title: "Large v3 (sıkıştırılmış)",
            summary: "Turbo'dan yavaş, genellikle daha doğru. Uzun ve zor cümleler için.",
            sizeBytes: 626_718_238,
            isRecommended: false
        ),
        WhisperModel(
            variant: "large-v3-v20240930",
            title: "Large v3 (tam)",
            summary: "En yüksek doğruluk hedefi, en yavaşı. Güçlü Mac ve bol disk için.",
            sizeBytes: 1_619_531_263,
            isRecommended: false
        ),
        WhisperModel(
            variant: "medium",
            title: "Medium",
            summary: "Orta sınıf. Large modellerden hızlı, ama Türkçede genelde onlardan geride.",
            sizeBytes: 1_529_654_233,
            isRecommended: false
        ),
        WhisperModel(
            variant: "small",
            title: "Small",
            summary: "Hafif ve hızlı. Basit, net konuşma için yeterli olabilir.",
            sizeBytes: 486_487_465,
            isRecommended: false
        ),
        WhisperModel(
            variant: "small_216MB",
            title: "Small (sıkıştırılmış)",
            summary: "Small'un küçültülmüş hali. Düşük disk ve bellek için.",
            sizeBytes: 217_350_763,
            isRecommended: false
        ),
        WhisperModel(
            variant: "base",
            title: "Base",
            summary: "Çok hızlı, Türkçede doğruluğu düşük. Deneme amaçlı.",
            sizeBytes: 146_719_453,
            isRecommended: false
        ),
        WhisperModel(
            variant: "tiny",
            title: "Tiny",
            summary: "En küçük ve en hızlı, Türkçe için yetersiz. Sadece deneme amaçlı.",
            sizeBytes: 76_635_397,
            isRecommended: false
        )
    ]

    public static func model(for variant: String) -> WhisperModel? {
        models.first { $0.variant == variant }
    }
}
