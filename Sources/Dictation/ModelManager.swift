import DictationKit
import Foundation

enum ModelDownloadState: Equatable {
    case downloading(Double)
    case failed(String)
}

enum ModelRowState: Equatable {
    case active
    case loading
    case downloading(Double)
    case downloadFailed(String)
    case loadFailed(String)
    case installed
    case partial
    case notInstalled
}

@MainActor
final class ModelManager: ObservableObject {
    private static let activeDefaultsKey = "dictation.activeModel"
    private static let percentScale = 100.0

    let transcriber: any SpeechTranscribing

    @Published private(set) var installedVariants: Set<String> = []
    @Published private(set) var partialVariants: Set<String> = []
    @Published private(set) var downloads: [String: ModelDownloadState] = [:]
    @Published private(set) var loadFailures: [String: String] = [:]
    @Published private(set) var activeVariant: String
    @Published private(set) var loadingVariant: String?
    @Published private(set) var diskUsageBytes: Int64 = 0
    @Published private(set) var isTranscriberReady = false

    var onStatusText: ((String) -> Void)?
    var onReady: (() -> Void)?
    var onUnloaded: (() -> Void)?

    private let storage: ModelStorage
    private let defaults: UserDefaults
    private var downloadTasks: [String: Task<Void, Never>] = [:]

    init(
        transcriber: any SpeechTranscribing = Transcriber(),
        storage: ModelStorage = .live,
        defaults: UserDefaults = .standard
    ) {
        self.transcriber = transcriber
        self.storage = storage
        self.defaults = defaults
        let stored = defaults.string(forKey: Self.activeDefaultsKey) ?? ""
        activeVariant = ModelCatalog.model(for: stored)?.variant ?? ModelCatalog.defaultVariant
        refresh()
    }

    var isBusyLoading: Bool { loadingVariant != nil }

    var activeModelTitle: String {
        ModelCatalog.model(for: activeVariant)?.title.text ?? activeVariant
    }

    func rowState(for model: WhisperModel) -> ModelRowState {
        let variant = model.variant
        switch downloads[variant] {
        case .downloading(let progress): return .downloading(progress)
        case .failed(let message): return .downloadFailed(message)
        case nil: break
        }
        if loadingVariant == variant { return .loading }
        if let message = loadFailures[variant] { return .loadFailed(message) }
        if installedVariants.contains(variant) {
            return variant == activeVariant && isTranscriberReady ? .active : .installed
        }
        if partialVariants.contains(variant) { return .partial }
        return .notInstalled
    }

    func refresh() {
        var installed = Set<String>()
        var partial = Set<String>()
        for model in ModelCatalog.models {
            if storage.isInstalled(model) {
                installed.insert(model.variant)
            } else if storage.installedBytes(model) > 0 {
                partial.insert(model.variant)
            }
        }
        installedVariants = installed
        partialVariants = partial
        diskUsageBytes = storage.totalBytesOnDisk()
    }

    func ensureActiveModelReady() async {
        guard !isTranscriberReady else {
            onReady?()
            return
        }
        guard loadingVariant == nil, let model = ModelCatalog.model(for: activeVariant) else { return }
        guard storage.isInstalled(model) else {
            onStatusText?(L10n.modelDownloading)
            await download(model).value
            return
        }
        await load(model)
    }

    @discardableResult
    func download(_ model: WhisperModel) -> Task<Void, Never> {
        if let running = downloadTasks[model.variant] { return running }
        downloads[model.variant] = .downloading(0)
        let task = Task { [weak self] in
            guard let self else { return }
            await self.runDownload(model)
        }
        downloadTasks[model.variant] = task
        return task
    }

    func cancelDownload(_ model: WhisperModel) {
        downloadTasks[model.variant]?.cancel()
    }

    func activate(_ model: WhisperModel) async {
        guard loadingVariant == nil, storage.isInstalled(model) else { return }
        await load(model)
    }

    func delete(_ model: WhisperModel) async {
        guard loadingVariant != model.variant else { return }
        let isActiveLoaded = model.variant == activeVariant && isTranscriberReady
        if isActiveLoaded {
            await transcriber.unload()
            isTranscriberReady = false
            onStatusText?(L10n.modelNotReady)
            onUnloaded?()
        }
        downloadTasks[model.variant]?.cancel()
        downloads[model.variant] = nil
        loadFailures[model.variant] = nil
        try? storage.delete(model)
        refresh()
    }

    private func runDownload(_ model: WhisperModel) async {
        let variant = model.variant
        do {
            try await storage.download(model) { [weak self] fraction in
                Task { @MainActor in self?.updateProgress(fraction, for: variant) }
            }
            downloads[variant] = nil
        } catch {
            downloads[variant] = nil
            if !Task.isCancelled {
                downloads[variant] = .failed(error.localizedDescription)
            }
        }
        downloadTasks[variant] = nil
        refresh()
        await loadIfNeeded(afterDownloading: model)
    }

    /// Loads a freshly downloaded model only if it is still the active one and nothing else is loaded or loading.
    private func loadIfNeeded(afterDownloading model: WhisperModel) async {
        guard model.variant == activeVariant, !isTranscriberReady, loadingVariant == nil else { return }
        guard storage.isInstalled(model) else {
            onStatusText?(L10n.modelDownloadFailed)
            return
        }
        await load(model)
    }

    private func updateProgress(_ fraction: Double, for variant: String) {
        guard case .downloading = downloads[variant] else { return }
        downloads[variant] = .downloading(fraction)
        guard !isTranscriberReady, variant == activeVariant else { return }
        onStatusText?(L10n.modelDownloading(percent: fraction * Self.percentScale))
    }

    private func load(_ model: WhisperModel) async {
        loadingVariant = model.variant
        loadFailures[model.variant] = nil
        onStatusText?(L10n.modelPreparing)
        do {
            try await transcriber.load(model: model)
            activeVariant = model.variant
            defaults.set(model.variant, forKey: Self.activeDefaultsKey)
            isTranscriberReady = true
            onStatusText?(L10n.ready)
            onReady?()
        } catch {
            loadFailures[model.variant] = error.localizedDescription
            onStatusText?(L10n.modelLoadFailed(error.localizedDescription))
        }
        loadingVariant = nil
    }

    static func preview() -> ModelManager {
        let manager = ModelManager()
        manager.installedVariants = ["large-v3-v20240930_turbo_632MB", "small_216MB"]
        manager.partialVariants = ["base"]
        manager.downloads = ["medium": .downloading(0.42), "tiny": .failed(L10n.noInternet)]
        manager.activeVariant = "large-v3-v20240930_turbo_632MB"
        manager.isTranscriberReady = true
        manager.diskUsageBytes = 863_000_000
        return manager
    }
}
