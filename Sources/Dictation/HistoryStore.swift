import DictationKit
import Foundation

struct HistoryEntry: Codable, Identifiable, Equatable {
    let id: UUID
    let date: Date
    let text: String
}

/// The latest transcriptions, kept only in a local file that other users cannot read.
@MainActor
final class HistoryStore: ObservableObject {
    static let maximumEntries = 50
    private static let enabledDefaultsKey = "dictation.historyEnabled"

    @Published private(set) var entries: [HistoryEntry] = []
    @Published var isEnabled: Bool {
        didSet { defaults.set(isEnabled, forKey: Self.enabledDefaultsKey) }
    }

    private let fileURL: URL
    private let defaults: UserDefaults

    init(
        fileURL: URL = AppPaths.supportDirectory.appendingPathComponent("history.json"),
        defaults: UserDefaults = .standard
    ) {
        self.fileURL = fileURL
        self.defaults = defaults
        isEnabled = defaults.object(forKey: Self.enabledDefaultsKey) as? Bool ?? true
        if let data = try? Data(contentsOf: fileURL) {
            entries = (try? JSONDecoder().decode([HistoryEntry].self, from: data)) ?? []
        }
    }

    func add(_ text: String) {
        guard isEnabled else { return }
        let entry = HistoryEntry(id: UUID(), date: Date(), text: text)
        entries = Array(([entry] + entries).prefix(Self.maximumEntries))
        save()
    }

    func remove(_ entry: HistoryEntry) {
        entries.removeAll { $0.id == entry.id }
        save()
    }

    func clear() {
        entries = []
        try? FileManager.default.removeItem(at: fileURL)
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(entries) else { return }
        let files = FileManager.default
        try? files.createDirectory(at: fileURL.deletingLastPathComponent(), withIntermediateDirectories: true)
        try? data.write(to: fileURL, options: .atomic)
        try? files.setAttributes([.posixPermissions: 0o600], ofItemAtPath: fileURL.path)
    }
}
