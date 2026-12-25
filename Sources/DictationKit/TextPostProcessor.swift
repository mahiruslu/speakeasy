import Foundation

/// Turns raw model output into the text the user meant: voice commands, then the user's replacements.
public struct TextPostProcessor: Sendable {
    private enum Command: CaseIterable {
        case newParagraph
        case newLine
        case deleteSentence

        var phrases: [String] {
            switch self {
            case .newParagraph: return ["yeni paragraf", "new paragraph"]
            case .newLine: return ["yeni satır", "new line"]
            case .deleteSentence: return ["bunu sil", "scratch that"]
            }
        }
    }

    private static let sentenceEnds: Set<Character> = [".", "!", "?", "…", "\n"]
    /// Whisper learned this from subtitles and produces it for noise without speech.
    private static let subtitleCredit = #"^\s*alt\s?yazı[\s:]*m\.?\s?k\.?\s*$"#

    private let replacements: [TextReplacement]
    private let areVoiceCommandsEnabled: Bool

    public init(replacements: [TextReplacement], areVoiceCommandsEnabled: Bool) {
        self.replacements = replacements
        self.areVoiceCommandsEnabled = areVoiceCommandsEnabled
    }

    public func process(_ text: String) -> String {
        guard text.range(of: Self.subtitleCredit, options: [.regularExpression, .caseInsensitive]) == nil else { return "" }
        let commanded = areVoiceCommandsEnabled ? Self.applyCommands(to: text) : text
        return replacements.reduce(commanded, Self.apply)
    }

    /// A command counts only when it stands alone between punctuation, so "tabloya yeni satır ekledim" stays text.
    private static func applyCommands(to text: String) -> String {
        var result = text
        while let (command, range) = firstCommand(in: result) {
            let before = String(result[..<range.lowerBound])
            let after = String(result[range.upperBound...])
            switch command {
            case .newParagraph: result = trimmedBeforeBreak(before) + "\n\n" + after
            case .newLine: result = trimmedBeforeBreak(before) + "\n" + after
            case .deleteSentence: result = joined(droppingLastSentence(of: before), after)
            }
        }
        return result
    }

    private static func firstCommand(in text: String) -> (Command, Range<String.Index>)? {
        Command.allCases.compactMap { command in
            let phrases = command.phrases.joined(separator: "|")
            let pattern = #"(?:^|(?<=[.!?,;:…\n]))[ \t]*(?:"# + phrases + #")[ \t]*(?:[.!?,;:…]+|$)[ \t]*"#
            return text.range(of: pattern, options: [.regularExpression, .caseInsensitive]).map { (command, $0) }
        }
        .min { $0.1.lowerBound < $1.1.lowerBound }
    }

    private static func trimmedBeforeBreak(_ text: String) -> String {
        var result = text
        while let last = result.last, ", ;:".contains(last) { result.removeLast() }
        return result
    }

    private static func droppingLastSentence(of text: String) -> String {
        var result = text
        while let last = result.last, !last.isLetter, !last.isNumber { result.removeLast() }
        while let last = result.last, !sentenceEnds.contains(last) { result.removeLast() }
        return result
    }

    private static func joined(_ before: String, _ after: String) -> String {
        guard let last = before.last, !after.isEmpty, !last.isWhitespace else { return before + after }
        return before + " " + after
    }

    /// Matches whole words, but lets a Turkish suffix follow after an apostrophe.
    private static func apply(_ text: String, _ replacement: TextReplacement) -> String {
        let heard = replacement.heard.trimmingCharacters(in: .whitespaces)
        guard !heard.isEmpty else { return text }
        let pattern = #"(?<![\p{L}\p{N}])"# + NSRegularExpression.escapedPattern(for: heard) + #"(?![\p{L}\p{N}])"#
        return text.replacingOccurrences(
            of: pattern,
            with: NSRegularExpression.escapedTemplate(for: replacement.written),
            options: [.regularExpression, .caseInsensitive]
        )
    }
}
