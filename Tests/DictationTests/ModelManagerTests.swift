@testable import Dictation
import DictationKit
import XCTest

@MainActor
final class ModelManagerTests: XCTestCase {
    func testRetryAfterFailedFirstDownloadLoadsTheModel() async {
        let fixture = Fixture()
        fixture.disk.isOnline = false
        await fixture.manager.ensureActiveModelReady()
        XCTAssertFalse(fixture.manager.isTranscriberReady)

        fixture.disk.isOnline = true
        await fixture.manager.download(fixture.defaultModel).value

        XCTAssertTrue(fixture.manager.isTranscriberReady)
        XCTAssertEqual(fixture.transcriber.loadedVariants, [fixture.defaultModel.variant])
    }

    func testFirstLaunchLoadsTheDownloadedModelOnce() async {
        let fixture = Fixture()
        await fixture.manager.ensureActiveModelReady()
        XCTAssertEqual(fixture.transcriber.loadedVariants, [fixture.defaultModel.variant])
    }

    func testDownloadingAnotherModelDoesNotActivateIt() async {
        let fixture = Fixture(installed: [ModelCatalog.defaultVariant])
        await fixture.manager.ensureActiveModelReady()
        await fixture.manager.download(fixture.tiny).value
        XCTAssertEqual(fixture.manager.activeVariant, fixture.defaultModel.variant)
    }

    func testStartupDownloadDoesNotReplaceAModelPickedMeanwhile() async {
        let fixture = Fixture(installed: ["tiny"])
        let download = Gate()
        fixture.disk.downloadGates[fixture.defaultModel.variant] = download
        let startup = Task { await fixture.manager.ensureActiveModelReady() }
        let isDownloading = await eventually { fixture.manager.downloads[fixture.defaultModel.variant] != nil }
        XCTAssertTrue(isDownloading)

        await fixture.manager.activate(fixture.tiny)
        download.open()
        await startup.value

        XCTAssertEqual(fixture.manager.activeVariant, "tiny")
        XCTAssertEqual(fixture.transcriber.loadedVariants, ["tiny"])
    }

    func testStartupDownloadDoesNotLoadAlongsideAnotherLoad() async {
        let fixture = Fixture(installed: ["tiny"])
        let download = Gate()
        let load = Gate()
        fixture.disk.downloadGates[fixture.defaultModel.variant] = download
        fixture.transcriber.loadGates["tiny"] = load
        let startup = Task { await fixture.manager.ensureActiveModelReady() }
        let activation = Task {
            _ = await eventually { fixture.manager.downloads[fixture.defaultModel.variant] != nil }
            await fixture.manager.activate(fixture.tiny)
        }
        let isLoading = await eventually { fixture.manager.loadingVariant == "tiny" }
        XCTAssertTrue(isLoading)

        download.open()
        await startup.value
        load.open()
        await activation.value

        XCTAssertEqual(fixture.transcriber.loadedVariants, ["tiny"])
        XCTAssertEqual(fixture.manager.activeVariant, "tiny")
    }
}
