@testable import Dictation
import DictationKit
import Foundation

struct FakeError: Error {}

/// Lets a test hold an async operation open until it decides to finish it.
@MainActor
final class Gate {
    private var isOpen = false
    private var waiters: [CheckedContinuation<Void, Never>] = []

    func wait() async {
        if isOpen { return }
        await withCheckedContinuation { waiters.append($0) }
    }

    func open() {
        isOpen = true
        waiters.forEach { $0.resume() }
        waiters = []
    }
}

@MainActor
final class FakeTranscriber: SpeechTranscribing {
    private(set) var loadedVariants: [String] = []
    var loadGates: [String: Gate] = [:]
    let transcribeGate = Gate()

    func load(model: WhisperModel) async throws {
        loadedVariants.append(model.variant)
        await loadGates[model.variant]?.wait()
    }

    func unload() async {}

    func transcribe(samples: [Float], language: DictationLanguage) async throws -> String {
        await transcribeGate.wait()
        return ""
    }
}

@MainActor
final class FakeDisk {
    var installed: Set<String> = []
    var isOnline = true
    var downloadGates: [String: Gate] = [:]

    var storage: ModelStorage {
        ModelStorage(
            isInstalled: { model in MainActor.assumeIsolated { self.installed.contains(model.variant) } },
            installedBytes: { _ in 0 },
            totalBytesOnDisk: { 0 },
            delete: { model in MainActor.assumeIsolated { _ = self.installed.remove(model.variant) } },
            download: { model, _ in try await self.download(model) }
        )
    }

    private func download(_ model: WhisperModel) async throws {
        await downloadGates[model.variant]?.wait()
        guard isOnline else { throw FakeError() }
        installed.insert(model.variant)
    }
}

final class FakeRecorder: AudioRecording {
    func start() throws {}
    func stop() -> [Float] { [] }
}

@MainActor
struct Fixture {
    let transcriber = FakeTranscriber()
    let disk = FakeDisk()
    let manager: ModelManager
    let defaultModel = ModelCatalog.model(for: ModelCatalog.defaultVariant)!
    let tiny = ModelCatalog.model(for: "tiny")!

    init(installed: Set<String> = []) {
        disk.installed = installed
        let suite = "speakeasy.tests"
        let defaults = UserDefaults(suiteName: suite)!
        defaults.removePersistentDomain(forName: suite)
        manager = ModelManager(transcriber: transcriber, storage: disk.storage, defaults: defaults)
    }
}

/// Runs pending main-actor work until the condition holds, or gives up.
@MainActor
func eventually(_ condition: () -> Bool) async -> Bool {
    for _ in 0..<200 {
        if condition() { return true }
        try? await Task.sleep(for: .milliseconds(5))
    }
    return condition()
}
