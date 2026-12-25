@testable import DictationKit
import XCTest

final class ModelStoreTests: XCTestCase {
    private var folder: URL!

    override func setUpWithError() throws {
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        for component in ["MelSpectrogram", "AudioEncoder", "TextDecoder"] {
            let weights = folder.appendingPathComponent("\(component).mlmodelc/weights")
            try FileManager.default.createDirectory(at: weights, withIntermediateDirectories: true)
            try Data([1]).write(to: weights.appendingPathComponent("weight.bin"))
            try Data([1]).write(to: folder.appendingPathComponent("\(component).mlmodelc/coremldata.bin"))
        }
        try Data("{}".utf8).write(to: folder.appendingPathComponent("config.json"))
    }

    override func tearDownWithError() throws {
        try FileManager.default.removeItem(at: folder)
    }

    func testCompleteFolderHasRequiredFiles() {
        XCTAssertTrue(ModelStore.hasRequiredFiles(in: folder))
    }

    func testFolderMissingASmallFileIsIncomplete() throws {
        try FileManager.default.removeItem(at: folder.appendingPathComponent("TextDecoder.mlmodelc/coremldata.bin"))
        XCTAssertFalse(ModelStore.hasRequiredFiles(in: folder))
    }
}
