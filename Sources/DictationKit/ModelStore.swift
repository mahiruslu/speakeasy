import Foundation
import WhisperKit

public enum ModelStore {
    private static let completeRatio = 0.97
    private static let requiredFiles = ["config.json"] + ["MelSpectrogram", "AudioEncoder", "TextDecoder"].flatMap {
        ["\($0).mlmodelc/coremldata.bin", "\($0).mlmodelc/weights/weight.bin"]
    }

    public static var repositoryDirectory: URL {
        AppPaths.modelsDirectory
            .appendingPathComponent("models", isDirectory: true)
            .appendingPathComponent("argmaxinc", isDirectory: true)
            .appendingPathComponent("whisperkit-coreml", isDirectory: true)
    }

    public static func folder(for model: WhisperModel) -> URL {
        repositoryDirectory.appendingPathComponent(model.repositoryFolderName, isDirectory: true)
    }

    public static func installedBytes(_ model: WhisperModel) -> Int64 {
        directorySize(folder(for: model))
    }

    public static func isInstalled(_ model: WhisperModel) -> Bool {
        hasRequiredFiles(in: folder(for: model))
            && Double(installedBytes(model)) >= Double(model.sizeBytes) * completeRatio
    }

    /// The size check alone would accept a folder that lacks one of the small files.
    static func hasRequiredFiles(in folder: URL) -> Bool {
        requiredFiles.allSatisfy { FileManager.default.fileExists(atPath: folder.appendingPathComponent($0).path) }
    }

    public static func totalBytesOnDisk() -> Int64 {
        directorySize(AppPaths.modelsDirectory)
    }

    public static func delete(_ model: WhisperModel) throws {
        let fileManager = FileManager.default
        let modelFolder = folder(for: model)
        if fileManager.fileExists(atPath: modelFolder.path) {
            try fileManager.removeItem(at: modelFolder)
        }
        let downloadCache = repositoryDirectory
            .appendingPathComponent(".cache/huggingface/download", isDirectory: true)
            .appendingPathComponent(model.repositoryFolderName, isDirectory: true)
        if fileManager.fileExists(atPath: downloadCache.path) {
            try fileManager.removeItem(at: downloadCache)
        }
    }

    public static func download(_ model: WhisperModel, onProgress: @escaping @Sendable (Double) -> Void) async throws {
        try FileManager.default.createDirectory(at: AppPaths.modelsDirectory, withIntermediateDirectories: true)
        _ = try await WhisperKit.download(
            variant: model.variant,
            downloadBase: AppPaths.modelsDirectory
        ) { progress in
            onProgress(progress.fractionCompleted)
        }
    }

    private static func directorySize(_ url: URL) -> Int64 {
        let keys: [URLResourceKey] = [.fileSizeKey, .isRegularFileKey]
        guard let enumerator = FileManager.default.enumerator(at: url, includingPropertiesForKeys: keys) else { return 0 }
        var total: Int64 = 0
        for case let fileURL as URL in enumerator {
            guard let values = try? fileURL.resourceValues(forKeys: Set(keys)), values.isRegularFile == true else { continue }
            total += Int64(values.fileSize ?? 0)
        }
        return total
    }
}
