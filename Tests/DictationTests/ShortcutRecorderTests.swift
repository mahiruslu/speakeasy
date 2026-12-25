import AppKit
@testable import Dictation
import XCTest

@MainActor
final class ShortcutRecorderTests: XCTestCase {
    func testBeginningTwiceKeepsOneSession() {
        _ = NSApplication.shared
        let recorder = ShortcutRecorder()
        var finishCount = 0
        recorder.begin(current: .standard) { _ in finishCount += 1 }
        recorder.begin(current: .standard) { _ in finishCount += 1 }
        let panels = NSApp.windows.filter { $0.title == L10n.recorderWindowTitle && $0.isVisible }
        XCTAssertEqual(panels.count, 1)

        panels.forEach { $0.close() }
        XCTAssertEqual(finishCount, 1)
    }
}
