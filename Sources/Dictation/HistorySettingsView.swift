import SwiftUI

struct HistorySettingsView: View {
    @ObservedObject var history: HistoryStore
    @State private var isConfirmingClear = false

    var body: some View {
        Form {
            Section {
                Toggle(L10n.historyToggle, isOn: $history.isEnabled)
                Button(L10n.historyClear, role: .destructive) { isConfirmingClear = true }
                    .disabled(history.entries.isEmpty)
            } footer: {
                SectionFooter(text: L10n.historyFooter(limit: HistoryStore.maximumEntries))
            }
            Section {
                if history.entries.isEmpty {
                    Text(L10n.historyEmpty).foregroundStyle(.secondary)
                }
                ForEach(history.entries) { entry in row(entry) }
            }
        }
        .formStyle(.grouped)
        .confirmationDialog(L10n.historyClear, isPresented: $isConfirmingClear) {
            Button(L10n.historyClear, role: .destructive) { history.clear() }
            Button(L10n.cancel, role: .cancel) {}
        }
    }

    private func row(_ entry: HistoryEntry) -> some View {
        HStack(alignment: .top, spacing: SettingsMetrics.rowSpacing) {
            VStack(alignment: .leading, spacing: 3) {
                Text(entry.text).textSelection(.enabled)
                Text(entry.date, format: .dateTime.day().month().hour().minute())
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Button { copy(entry.text) } label: { Image(systemName: "doc.on.doc") }
                .help(L10n.copy)
            Button(role: .destructive) { history.remove(entry) } label: { Image(systemName: "trash") }
                .help(L10n.delete)
        }
    }

    private func copy(_ text: String) {
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
    }
}
