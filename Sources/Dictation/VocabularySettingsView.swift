import DictationKit
import SwiftUI

struct VocabularySettingsView: View {
    private static let editorHeight: CGFloat = 220

    @ObservedObject var settings: SettingsStore

    /// Blank lines are kept while typing; the prompt ignores them.
    private var termsText: Binding<String> {
        Binding(
            get: { settings.vocabulary.terms.joined(separator: "\n") },
            set: { settings.vocabulary.terms = $0.components(separatedBy: "\n") }
        )
    }

    var body: some View {
        Form {
            Section {
                TextEditor(text: termsText)
                    .font(.body)
                    .frame(height: Self.editorHeight)
                    .accessibilityLabel(L10n.sectionTerms)
            } header: {
                Text(L10n.sectionTerms)
            } footer: {
                SectionFooter(text: L10n.termsFooter(limit: Vocabulary.maximumPromptTerms))
            }
            Section {
                ForEach($settings.vocabulary.replacements) { $replacement in
                    HStack(spacing: SettingsMetrics.rowSpacing) {
                        TextField(L10n.heard, text: $replacement.heard, prompt: Text(L10n.heard))
                        Image(systemName: "arrow.right").foregroundStyle(.secondary)
                        TextField(L10n.written, text: $replacement.written, prompt: Text(L10n.written))
                        Button(role: .destructive) {
                            settings.vocabulary.replacements.removeAll { $0.id == replacement.id }
                        } label: {
                            Image(systemName: "trash")
                        }
                        .help(L10n.delete)
                    }
                    .labelsHidden()
                }
                Button(L10n.addReplacement) {
                    settings.vocabulary.replacements.append(TextReplacement(heard: "", written: ""))
                }
            } header: {
                Text(L10n.sectionReplacements)
            } footer: {
                SectionFooter(text: L10n.replacementsFooter)
            }
        }
        .formStyle(.grouped)
    }
}
