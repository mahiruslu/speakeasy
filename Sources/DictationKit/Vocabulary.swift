import Foundation

public struct TextReplacement: Codable, Hashable, Identifiable, Sendable {
    public var id: UUID
    public var heard: String
    public var written: String

    public init(id: UUID = UUID(), heard: String, written: String) {
        self.id = id
        self.heard = heard
        self.written = written
    }
}

/// The user's own words: terms hint the model, replacements fix the text afterwards.
public struct Vocabulary: Codable, Equatable, Sendable {
    /// Every prompt token costs decoding time, so only the first terms are used as hints.
    public static let maximumPromptTerms = 40

    public var terms: [String]
    public var replacements: [TextReplacement]

    public init(terms: [String], replacements: [TextReplacement] = []) {
        self.terms = terms
        self.replacements = replacements
    }

    public static let standard = Vocabulary(terms: [
        "Claude", "GitHub", "backend", "frontend", "API", "pull request", "deploy", "staging", "unit test", "meeting"
    ])
}

enum DecodingPrompt {
    /// Whisper imitates the style of its prompt. Natural sentences that mix Turkish and English make it keep
    /// English words in English spelling; a bare word list did not help in measurements.
    private static let mixedTurkish = """
    Dün Slack'te channel'a mesaj attım, update'i release notes'a ekledim. \
    Script'i local'de run ettim, output'u check edip ticket'ı kapattım. \
    Design'ı Figma'da share eder misin?
    """

    static func text(languageCode: String, terms: [String]) -> String? {
        guard languageCode == "tr" else { return nil }
        let used = terms
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .prefix(Vocabulary.maximumPromptTerms)
        return used.isEmpty ? mixedTurkish : mixedTurkish + " " + used.joined(separator: ", ") + "."
    }
}
