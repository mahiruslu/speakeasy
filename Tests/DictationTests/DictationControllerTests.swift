@testable import Dictation
import DictationKit
import XCTest

@MainActor
final class DictationControllerTests: XCTestCase {
    func testDeletingActiveModelWhileTranscribingLeavesAppNotReady() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        let controller = makeController(fixture) { true }
        await controller.start()
        controller.hotKeyPressed()
        controller.hotKeyPressed()
        XCTAssertEqual(controller.state, .transcribing)

        await fixture.manager.delete(fixture.defaultModel)
        fixture.transcriber.transcribeGate.open()
        let isFinished = await eventually { controller.state != .transcribing }

        XCTAssertTrue(isFinished)
        XCTAssertEqual(controller.state, .loading)
    }

    func testFinishedTranscriptionReturnsToIdle() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        let controller = makeController(fixture) { true }
        await controller.start()
        controller.hotKeyPressed()
        controller.hotKeyPressed()
        fixture.transcriber.transcribeGate.open()
        let isIdle = await eventually { controller.state == .idle }
        XCTAssertTrue(isIdle)
    }

    func testGrantingMicrophoneLaterMakesDictationReady() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        var isGranted = false
        let controller = makeController(fixture) { isGranted }
        await controller.start()
        XCTAssertEqual(controller.state, .microphoneDenied)

        isGranted = true
        await controller.retryMicrophoneAccess()

        XCTAssertEqual(controller.state, .idle)
    }

    func testGrantingMicrophoneWithModelAlreadyLoadedMakesDictationReady() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        var isGranted = false
        let controller = makeController(fixture) { isGranted }
        await controller.start()
        await fixture.manager.activate(fixture.defaultModel)

        isGranted = true
        await controller.retryMicrophoneAccess()

        XCTAssertEqual(controller.state, .idle)
        XCTAssertEqual(fixture.transcriber.loadedVariants.count, 1)
    }

    func testHotKeyRechecksDeniedMicrophone() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        var isGranted = false
        let controller = makeController(fixture) { isGranted }
        await controller.start()

        isGranted = true
        controller.hotKeyPressed()
        let isIdle = await eventually { controller.state == .idle }

        XCTAssertTrue(isIdle)
    }

    func testCancellingARecordingTranscribesNothing() async {
        let session = await Session.ready(text: "Merhaba.")
        session.controller.hotKeyPressed()
        session.controller.cancel()
        XCTAssertEqual(session.controller.state, .idle)
        XCTAssertEqual(session.recorder.stopCount, 1)
        XCTAssertEqual(session.clipboard, "old")
    }

    func testCancellingATranscriptionLeavesTheClipboardAlone() async {
        let session = await Session.ready(text: "Merhaba.", isTranscriptionHeld: true)
        session.dictate()
        session.controller.cancel()
        session.fixture.transcriber.transcribeGate.open()
        let isIdle = await eventually { session.controller.state == .idle }
        XCTAssertTrue(isIdle)
        XCTAssertEqual(session.clipboard, "old")
        XCTAssertTrue(session.history.entries.isEmpty)
    }

    func testForgottenRecordingStopsAndIsTranscribed() async {
        let session = await Session.ready(text: "Merhaba.", maximumRecording: .milliseconds(20))
        session.controller.hotKeyPressed()
        let isDelivered = await eventually { session.clipboard == "Merhaba." }
        XCTAssertTrue(isDelivered)
    }

    func testPastingPutsThePreviousClipboardBack() async {
        let session = await Session.ready(text: "Merhaba.", canPaste: true)
        session.dictate()
        let isRestored = await eventually { session.pasted.value != nil && session.clipboard == "old" }
        XCTAssertTrue(isRestored)
        XCTAssertEqual(session.pasted.value, "Merhaba.")
    }

    func testClipboardKeepsTheTextWhenRestoringIsOff() async {
        let session = await Session.ready(text: "Merhaba.", canPaste: true)
        session.settings.isClipboardRestoreEnabled = false
        session.dictate()
        _ = await eventually { session.pasted.value != nil && session.controller.state == .idle }
        try? await Task.sleep(for: .milliseconds(100))
        XCTAssertEqual(session.clipboard, "Merhaba.")
    }

    func testSettingsReachTheRecordingAndTheText() async {
        let session = await Session.ready(text: "Klod geldi. Yeni satır. Tamam.")
        session.settings.microphoneUID = "usb-mic"
        session.settings.vocabulary = Vocabulary(
            terms: ["Claude"], replacements: [TextReplacement(heard: "klod", written: "Claude")]
        )
        session.dictate()
        let isDelivered = await eventually { session.controller.state == .idle }
        XCTAssertTrue(isDelivered)
        XCTAssertEqual(session.clipboard, "Claude geldi.\nTamam.")
        XCTAssertEqual(session.history.entries.map(\.text), ["Claude geldi.\nTamam."])
        XCTAssertEqual(session.recorder.deviceUID, "usb-mic")
        XCTAssertEqual(session.fixture.transcriber.receivedTerms, ["Claude"])
    }

    private func makeController(_ fixture: Fixture, access: @escaping () -> Bool) -> DictationController {
        Session(fixture: fixture, access: access).controller
    }
}

@MainActor
final class Box<Value> {
    var value: Value?
}

/// A controller whose clipboard, sounds, toasts and key presses stay inside the test.
@MainActor
struct Session {
    let fixture: Fixture
    let settings: SettingsStore
    let history: HistoryStore
    let recorder = FakeRecorder()
    let pasted = Box<String>()
    let controller: DictationController
    private let pasteboard = NSPasteboard.withUniqueName()

    var clipboard: String? { pasteboard.string(forType: .string) }

    init(
        fixture: Fixture,
        canPaste: Bool = false,
        maximumRecording: Duration = .seconds(60),
        access: @escaping () -> Bool = { true }
    ) {
        self.fixture = fixture
        settings = SettingsStore(shortcut: .standard, defaults: fixture.defaults)
        history = HistoryStore(
            fileURL: FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json"),
            defaults: fixture.defaults
        )
        pasteboard.clearContents()
        pasteboard.setString("old", forType: .string)
        let output = DictationOutput(
            pasteboard: pasteboard,
            canPaste: { canPaste },
            paste: { [pasted, pasteboard] in pasted.value = pasteboard.string(forType: .string) },
            showToast: { _, _ in },
            playSound: { _ in }
        )
        controller = DictationController(
            settings: settings,
            modelManager: fixture.manager,
            history: history,
            recorder: recorder,
            output: output,
            timing: DictationTiming(
                recordingTail: .milliseconds(5),
                pasteDelay: .milliseconds(5),
                clipboardRestoreDelay: .milliseconds(30),
                maximumRecording: maximumRecording
            ),
            requestMicrophoneAccess: { access() }
        )
    }

    static func ready(
        text: String,
        canPaste: Bool = false,
        isTranscriptionHeld: Bool = false,
        maximumRecording: Duration = .seconds(60)
    ) async -> Session {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        fixture.transcriber.text = text
        if !isTranscriptionHeld { fixture.transcriber.transcribeGate.open() }
        let session = Session(fixture: fixture, canPaste: canPaste, maximumRecording: maximumRecording)
        await session.controller.start()
        return session
    }

    func dictate() {
        controller.hotKeyPressed()
        controller.hotKeyPressed()
    }
}
