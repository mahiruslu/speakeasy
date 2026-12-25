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

    private func makeController(_ fixture: Fixture, access: @escaping () -> Bool) -> DictationController {
        DictationController(
            settings: SettingsStore(shortcut: .standard),
            modelManager: fixture.manager,
            recorder: FakeRecorder(),
            requestMicrophoneAccess: { access() }
        )
    }
}
