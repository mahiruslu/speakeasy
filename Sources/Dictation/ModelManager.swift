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

    let transcriber = Transcriber()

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

    private var downloadTasks: [String: Task<Void, Never>] = [:]

    init() {
        let stored = UserDefaults.standard.string(forKey: Self.activeDefaultsKey) ?? ""
        activeVariant = ModelCatalog.model(for: stored)?.variant ?? ModelCatalog.defaultVariant
        refresh()
    }

    var isBusyLoading: Bool { loadingVariant != nil }

    var activeModelTitle: String {
        ModelCatalog.model(for: activeVariant)?.title ?? activeVariant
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
            if ModelStore.isInstalled(model) {
                installed.insert(model.variant)
            } else if ModelStore.installedBytes(model) > 0 {
                partial.insert(model.variant)
            }
        }
        installedVariants = installed
        partialVariants = partial
        diskUsageBytes = ModelStore.totalBytesOnDisk()
    }

    func ensureActiveModelReady() async {
        guard let model = ModelCatalog.model(for: activeVariant) else { return }
        if !ModelStore.isInstalled(model) {
            onStatusText?("Model indiriliyor")
            await download(model).value
            guard ModelStore.isInstalled(model) else {
                onStatusText?("Model indirilemedi")
                return
            }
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
        guard loadingVariant == nil, ModelStore.isInstalled(model) else { return }
        await load(model)
    }

    func delete(_ model: WhisperModel) {
        let isActiveInstalled = model.variant == activeVariant && installedVariants.contains(model.variant)
        guard !isActiveInstalled else { return }
        downloadTasks[model.variant]?.cancel()
        downloads[model.variant] = nil
        loadFailures[model.variant] = nil
        try? ModelStore.delete(model)
        refresh()
    }

    private func runDownload(_ model: WhisperModel) async {
        let variant = model.variant
        do {
            try await ModelStore.download(model) { [weak self] fraction in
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
    }

    private func updateProgress(_ fraction: Double, for variant: String) {
        guard case .downloading = downloads[variant] else { return }
        downloads[variant] = .downloading(fraction)
        guard !isTranscriberReady, variant == activeVariant else { return }
        onStatusText?(String(format: "Model indiriliyor %%%.0f", fraction * Self.percentScale))
    }

    private func load(_ model: WhisperModel) async {
        loadingVariant = model.variant
        loadFailures[model.variant] = nil
        onStatusText?("Model hazırlanıyor (ilk açılış birkaç dakika sürebilir)")
        do {
            try await transcriber.load(model: model)
            activeVariant = model.variant
            UserDefaults.standard.set(model.variant, forKey: Self.activeDefaultsKey)
            isTranscriberReady = true
            onStatusText?("Hazır")
            onReady?()
        } catch {
            loadFailures[model.variant] = error.localizedDescription
            onStatusText?("Model yüklenemedi: \(error.localizedDescription)")
        }
        loadingVariant = nil
    }

    static func preview() -> ModelManager {
        let manager = ModelManager()
        manager.installedVariants = ["large-v3-v20240930_turbo_632MB", "small_216MB"]
        manager.partialVariants = ["base"]
        manager.downloads = ["medium": .downloading(0.42), "tiny": .failed("İnternet bağlantısı yok")]
        manager.activeVariant = "large-v3-v20240930_turbo_632MB"
        manager.isTranscriberReady = true
        manager.diskUsageBytes = 863_000_000
        return manager
    }
}
