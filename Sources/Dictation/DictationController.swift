import AppKit
import DictationKit

enum DictationState {
    case loading
    case idle
    case recording
    case transcribing
    case microphoneDenied
}

@MainActor
final class DictationController {
    private static let holdThreshold: TimeInterval = 0.35
    private static let pasteDelay = Duration.milliseconds(60)

    var onStateChange: ((DictationState) -> Void)?
    var onStatusText: ((String) -> Void)?

    private(set) var state: DictationState = .loading {
        didSet { onStateChange?(state) }
    }
    private(set) var lastText = ""

    private let settings: SettingsStore
    private let modelManager: ModelManager
    private let recorder = AudioRecorder()
    private let toast = ToastPresenter()
    private var pressDate: Date?

    init(settings: SettingsStore, modelManager: ModelManager) {
        self.settings = settings
        self.modelManager = modelManager
        modelManager.onStatusText = { [weak self] text in self?.onStatusText?(text) }
        modelManager.onReady = { [weak self] in self?.handleModelReady() }
        modelManager.onUnloaded = { [weak self] in self?.handleModelUnloaded() }
    }

    func start() async {
        guard await AudioRecorder.requestMicrophoneAccess() else {
            state = .microphoneDenied
            onStatusText?(L10n.microphoneDenied)
            return
        }
        await modelManager.ensureActiveModelReady()
    }

    func hotKeyPressed() {
        switch state {
        case .idle: beginRecording()
        case .recording: finishRecording()
        case .loading: onStatusText?(L10n.modelNotReady)
        case .transcribing, .microphoneDenied: break
        }
    }

    func hotKeyReleased() {
        guard state == .recording, let pressDate else { return }
        let heldDuration = Date().timeIntervalSince(pressDate)
        guard heldDuration >= Self.holdThreshold else { return }
        finishRecording()
    }

    func copyLastTextToPasteboard() {
        guard !lastText.isEmpty else { return }
        writeToPasteboard(lastText)
        toast.show(title: L10n.toastCopiedAgain, message: lastText)
    }

    private func handleModelReady() {
        guard state == .loading else { return }
        state = .idle
    }

    private func handleModelUnloaded() {
        guard state == .idle else { return }
        state = .loading
    }

    private func beginRecording() {
        do {
            try recorder.start()
        } catch {
            onStatusText?(L10n.recordingFailed(error.localizedDescription))
            NSSound(named: "Basso")?.play()
            return
        }
        pressDate = Date()
        state = .recording
        onStatusText?(L10n.listening)
        NSSound(named: "Tink")?.play()
    }

    private func finishRecording() {
        let samples = recorder.stop()
        pressDate = nil
        state = .transcribing
        onStatusText?(L10n.transcribing)
        let selectedLanguage = settings.language
        Task {
            await transcribe(samples: samples, language: selectedLanguage)
        }
    }

    private func transcribe(samples: [Float], language: DictationLanguage) async {
        do {
            let text = try await modelManager.transcriber.transcribe(samples: samples, language: language)
            guard !text.isEmpty else {
                onStatusText?(L10n.noSpeech)
                state = .idle
                return
            }
            lastText = text
            writeToPasteboard(text)
            if settings.shouldAutoPaste {
                try? await Task.sleep(for: Self.pasteDelay)
                PasteInjector.paste()
                toast.show(title: L10n.toastPasted, message: text)
                onStatusText?(L10n.pasted)
            } else {
                toast.show(title: L10n.toastCopied, message: text)
                onStatusText?(L10n.copiedPressPaste)
            }
            NSSound(named: "Pop")?.play()
        } catch {
            onStatusText?(L10n.error(error.localizedDescription))
            NSSound(named: "Basso")?.play()
        }
        state = .idle
    }

    private func writeToPasteboard(_ text: String) {
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(text, forType: .string)
    }
}
