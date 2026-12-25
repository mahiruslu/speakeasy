import Foundation
import WhisperKit

public enum TranscriberError: Error, LocalizedError {
    case notLoaded

    public var errorDescription: String? {
        switch self {
        case .notLoaded: return AppLanguage.pick("Model henüz yüklenmedi", "Model is not loaded yet")
        }
    }
}

public actor Transcriber {
    private static let minimumSampleCount = 4_800
    private static let silenceThreshold: Float = 0.003

    private var pipeline: WhisperKit?

    public init() {}

    public var isLoaded: Bool { pipeline != nil }

    public var loadedVariant: String?

    public func load(model: WhisperModel) async throws {
        let config = WhisperKitConfig(
            downloadBase: AppPaths.modelsDirectory,
            modelFolder: ModelStore.folder(for: model).path,
            verbose: false,
            prewarm: true,
            load: true,
            download: false
        )
        let loaded = try await WhisperKit(config)
        pipeline = loaded
        loadedVariant = model.variant
    }

    public func unload() {
        pipeline = nil
        loadedVariant = nil
    }

    private static let englishPreferenceMargin: Float = 0.02

    /// `terms` are words the user expects, used to steer spelling in Turkish speech.
    public func transcribe(samples: [Float], language: DictationLanguage, terms: [String] = []) async throws -> String {
        guard Self.hasSpeech(samples) else { return "" }
        let languageCode: String
        switch language {
        case .turkish, .english: languageCode = language.rawValue
        case .auto: languageCode = try await detectedLanguageCode(samples: samples)
        case .turkishEnglish:
            guard try await detectedLanguageCode(samples: samples) == "en" else {
                languageCode = "tr"
                break
            }
            // Mixed speech is often detected as English, so let both languages compete, without a prompt bias.
            let turkish = try await decode(samples: samples, languageCode: "tr", isDeterministic: true)
            let english = try await decode(samples: samples, languageCode: "en", isDeterministic: true)
            let isEnglishClearlyBetter = english.avgLogprob > turkish.avgLogprob + Self.englishPreferenceMargin
            if !english.text.isEmpty, turkish.text.isEmpty || isEnglishClearlyBetter { return english.text }
            languageCode = "tr"
        }
        let prompt = DecodingPrompt.text(languageCode: languageCode, terms: terms)
        return try await decode(samples: samples, languageCode: languageCode, prompt: prompt).text
    }

    private func detectedLanguageCode(samples: [Float]) async throws -> String {
        guard let pipeline else { throw TranscriberError.notLoaded }
        return try await pipeline.detectLangauge(audioArray: samples).language
    }

    public func score(samples: [Float], languageCode: String) async throws -> (text: String, avgLogprob: Float) {
        try await decode(samples: samples, languageCode: languageCode, isDeterministic: true)
    }

    private func decode(samples: [Float], languageCode: String, prompt: String? = nil, isDeterministic: Bool = false) async throws -> (text: String, avgLogprob: Float) {
        guard let pipeline else { throw TranscriberError.notLoaded }
        let options = DecodingOptions(
            task: .transcribe,
            language: languageCode,
            temperature: 0,
            temperatureFallbackCount: isDeterministic ? 0 : 5,
            detectLanguage: false,
            skipSpecialTokens: true,
            withoutTimestamps: true,
            // The default skips the last second of audio, which loses short recordings such as "evet" entirely.
            windowClipTime: 0,
            promptTokens: prompt.flatMap { pipeline.tokenizer?.encode(text: " " + $0) },
            chunkingStrategy: .vad
        )
        let results = try await pipeline.transcribe(audioArray: samples, decodeOptions: options)
        let segments = results.flatMap(\.segments)
        let average = segments.isEmpty ? -10 : segments.map(\.avgLogprob).reduce(0, +) / Float(segments.count)
        let text = results.map(\.text).joined(separator: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return (text, average)
    }

    static func hasSpeech(_ samples: [Float]) -> Bool {
        guard samples.count >= minimumSampleCount else { return false }
        let peak = samples.reduce(Float(0)) { max($0, abs($1)) }
        return peak > silenceThreshold
    }
}
