import AppKit
import DictationKit

enum DictationState {
    case loading
    case idle
    case recording
    case transcribing
    case microphoneDenied
}

struct DictationTiming {
    /// Audio arrives in chunks, so stopping right at key release would cut off the last syllable.
    var recordingTail = Duration.milliseconds(150)
    var pasteDelay = Duration.milliseconds(60)
    /// The target app reads the clipboard some time after Cmd+V arrives.
    var clipboardRestoreDelay = Duration.seconds(1)
    var maximumRecording = Duration.seconds(600)
}

/// Everything a finished dictation touches outside the app.
@MainActor
struct DictationOutput {
    var pasteboard: NSPasteboard
    var canPaste: () -> Bool
    var paste: () -> Void
    var showToast: (_ title: String, _ message: String) -> Void
    var playSound: (String) -> Void

    static func live(settings: SettingsStore) -> DictationOutput {
        let toast = ToastPresenter()
        return DictationOutput(
            pasteboard: .general,
            canPaste: { settings.shouldAutoPaste },
            paste: { PasteInjector.paste() },
            showToast: { toast.show(title: $0, message: $1) },
            playSound: { NSSound(named: $0)?.play() }
        )
    }
}

@MainActor
final class DictationController {
    private static let holdThreshold: TimeInterval = 0.35

    var onStateChange: ((DictationState) -> Void)?
    var onStatusText: ((String) -> Void)?

    private(set) var state: DictationState = .loading {
        didSet { onStateChange?(state) }
    }
    private(set) var lastText: String

    var level: Float { recorder.level }

    private let settings: SettingsStore
    private let modelManager: ModelManager
    private let history: HistoryStore
    private let recorder: any AudioRecording
    private let output: DictationOutput
    private let timing: DictationTiming
    private let requestMicrophoneAccess: () async -> Bool
    private var pressDate: Date?
    private var limitTask: Task<Void, Never>?
    private var transcriptionTask: Task<Void, Never>?

    init(
        settings: SettingsStore,
        modelManager: ModelManager,
        history: HistoryStore,
        recorder: any AudioRecording = AudioRecorder(),
        output: DictationOutput? = nil,
        timing: DictationTiming = DictationTiming(),
        requestMicrophoneAccess: @escaping () async -> Bool = AudioRecorder.requestMicrophoneAccess
    ) {
        self.settings = settings
        self.modelManager = modelManager
        self.history = history
        self.recorder = recorder
        self.output = output ?? .live(settings: settings)
        self.timing = timing
        self.requestMicrophoneAccess = requestMicrophoneAccess
        lastText = history.entries.first?.text ?? ""
        modelManager.onStatusText = { [weak self] text in self?.onStatusText?(text) }
        modelManager.onReady = { [weak self] in self?.handleModelReady() }
        modelManager.onUnloaded = { [weak self] in self?.handleModelUnloaded() }
    }

    func start() async {
        guard await requestMicrophoneAccess() else {
            state = .microphoneDenied
            onStatusText?(L10n.microphoneDenied)
            return
        }
        await modelManager.ensureActiveModelReady()
    }

    /// Picks up a microphone permission that was granted after launch.
    func retryMicrophoneAccess() async {
        guard state == .microphoneDenied, await requestMicrophoneAccess() else { return }
        guard state == .microphoneDenied else { return }
        state = .loading
        await modelManager.ensureActiveModelReady()
    }

    func hotKeyPressed() {
        switch state {
        case .idle: beginRecording()
        case .recording: finishRecording()
        case .loading: onStatusText?(L10n.modelNotReady)
        case .microphoneDenied: Task { await handlePressWithoutMicrophone() }
        case .transcribing: break
        }
    }

    func hotKeyReleased() {
        guard state == .recording, let pressDate else { return }
        let heldDuration = Date().timeIntervalSince(pressDate)
        guard heldDuration >= Self.holdThreshold else { return }
        finishRecording()
    }

    /// Drops the current recording or transcription without touching the clipboard.
    func cancel() {
        switch state {
        case .recording:
            endRecordingSession()
            _ = recorder.stop()
            onStatusText?(L10n.cancelled)
            returnToRest()
        case .transcribing:
            transcriptionTask?.cancel()
        case .loading, .idle, .microphoneDenied:
            break
        }
    }

    func copyLastTextToPasteboard() {
        copy(lastText)
    }

    func copy(_ text: String) {
        guard !text.isEmpty else { return }
        writeToPasteboard(text)
        output.showToast(L10n.toastCopiedAgain, text)
    }

    private func handleModelReady() {
        guard state == .loading else { return }
        state = .idle
    }

    private func handleModelUnloaded() {
        guard state == .idle else { return }
        state = .loading
    }

    private func handlePressWithoutMicrophone() async {
        await retryMicrophoneAccess()
        guard state == .microphoneDenied else { return }
        onStatusText?(L10n.microphoneDenied)
        output.playSound("Basso")
    }

    /// The active model may have been deleted while recording or transcribing.
    private func returnToRest() {
        state = modelManager.isTranscriberReady ? .idle : .loading
    }

    private func beginRecording() {
        do {
            try recorder.start(deviceUID: settings.microphoneUID)
        } catch {
            onStatusText?(L10n.recordingFailed(error.localizedDescription))
            output.playSound("Basso")
            return
        }
        pressDate = Date()
        state = .recording
        onStatusText?(L10n.listening)
        output.playSound("Tink")
        limitTask = Task { [weak self, timing] in
            try? await Task.sleep(for: timing.maximumRecording)
            guard !Task.isCancelled else { return }
            self?.finishRecording()
        }
    }

    private func endRecordingSession() {
        limitTask?.cancel()
        limitTask = nil
        pressDate = nil
    }

    private func finishRecording() {
        guard state == .recording else { return }
        endRecordingSession()
        state = .transcribing
        onStatusText?(L10n.transcribing)
        transcriptionTask = Task {
            try? await Task.sleep(for: timing.recordingTail)
            await transcribe(samples: recorder.stop())
            returnToRest()
        }
    }

    private func transcribe(samples: [Float]) async {
        do {
            try Task.checkCancellation()
            let raw = try await modelManager.transcriber.transcribe(
                samples: samples, language: settings.language, terms: settings.vocabulary.terms
            )
            try Task.checkCancellation()
            let text = TextPostProcessor(
                replacements: settings.vocabulary.replacements,
                areVoiceCommandsEnabled: settings.areVoiceCommandsEnabled
            ).process(raw)
            guard !text.isEmpty else {
                onStatusText?(L10n.noSpeech)
                return
            }
            await deliver(text)
        } catch {
            guard !Task.isCancelled else {
                onStatusText?(L10n.cancelled)
                return
            }
            onStatusText?(L10n.error(error.localizedDescription))
            output.playSound("Basso")
        }
    }

    private func deliver(_ text: String) async {
        lastText = text
        history.add(text)
        if output.canPaste() {
            let previous = settings.isClipboardRestoreEnabled ? PasteboardSnapshot(of: output.pasteboard) : nil
            writeToPasteboard(text)
            let changeCount = output.pasteboard.changeCount
            try? await Task.sleep(for: timing.pasteDelay)
            output.paste()
            output.showToast(L10n.toastPasted, text)
            onStatusText?(L10n.pasted)
            if let previous { restoreClipboard(previous, writtenAt: changeCount) }
        } else {
            writeToPasteboard(text)
            output.showToast(L10n.toastCopied, text)
            onStatusText?(L10n.copiedPressPaste)
        }
        output.playSound("Pop")
    }

    private func restoreClipboard(_ snapshot: PasteboardSnapshot, writtenAt changeCount: Int) {
        Task { [output, timing] in
            try? await Task.sleep(for: timing.clipboardRestoreDelay)
            snapshot.restore(to: output.pasteboard, ifUnchangedSince: changeCount)
        }
    }

    private func writeToPasteboard(_ text: String) {
        output.pasteboard.clearContents()
        output.pasteboard.setString(text, forType: .string)
    }
}
