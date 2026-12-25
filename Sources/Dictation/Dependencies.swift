import DictationKit
import Foundation

protocol SpeechTranscribing: Sendable {
    func load(model: WhisperModel) async throws
    func unload() async
    func transcribe(samples: [Float], language: DictationLanguage, terms: [String]) async throws -> String
}

extension Transcriber: SpeechTranscribing {}

protocol AudioRecording {
    var level: Float { get }
    func start(deviceUID: String?) throws
    func stop() -> [Float]
}

extension AudioRecorder: AudioRecording {}

/// On-disk model operations, replaceable in tests.
struct ModelStorage {
    var isInstalled: (WhisperModel) -> Bool
    var installedBytes: (WhisperModel) -> Int64
    var totalBytesOnDisk: () -> Int64
    var delete: (WhisperModel) throws -> Void
    var download: (WhisperModel, @escaping @Sendable (Double) -> Void) async throws -> Void

    static var live: ModelStorage {
        ModelStorage(
            isInstalled: { ModelStore.isInstalled($0) },
            installedBytes: { ModelStore.installedBytes($0) },
            totalBytesOnDisk: { ModelStore.totalBytesOnDisk() },
            delete: { try ModelStore.delete($0) },
            download: { try await ModelStore.download($0, onProgress: $1) }
        )
    }
}
