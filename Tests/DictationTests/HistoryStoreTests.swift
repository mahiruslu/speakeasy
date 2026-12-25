@testable import Dictation
import XCTest

@MainActor
final class HistoryStoreTests: XCTestCase {
    private let file = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID()).json")
    private let defaults = Fixture().defaults

    func testNewestEntriesSurviveARelaunch() {
        let store = HistoryStore(fileURL: file, defaults: defaults)
        (0...HistoryStore.maximumEntries).forEach { store.add("\($0)") }
        let reloaded = HistoryStore(fileURL: file, defaults: defaults)
        XCTAssertEqual(reloaded.entries.count, HistoryStore.maximumEntries)
        XCTAssertEqual(reloaded.entries.first?.text, "\(HistoryStore.maximumEntries)")
        store.clear()
    }

    func testFileIsPrivateAndRemovedWhenCleared() throws {
        let store = HistoryStore(fileURL: file, defaults: defaults)
        store.add("secret")
        let permissions = try FileManager.default.attributesOfItem(atPath: file.path)[.posixPermissions] as? Int
        XCTAssertEqual(permissions, 0o600)
        store.clear()
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }

    func testNothingIsWrittenWhenDisabled() {
        let store = HistoryStore(fileURL: file, defaults: defaults)
        store.isEnabled = false
        store.add("secret")
        XCTAssertTrue(store.entries.isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: file.path))
    }
}
