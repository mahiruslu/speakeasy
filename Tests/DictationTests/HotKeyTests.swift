import Carbon.HIToolbox
@testable import Dictation
import XCTest

@MainActor
final class HotKeyTests: XCTestCase {
    func testEachHotKeyHandlesOnlyItsOwnEvents() throws {
        _ = NSApplication.shared
        let first = HotKey(identifier: 101)
        let second = HotKey(identifier: 102)
        var presses: [Int] = []
        first.onPress = { presses.append(1) }
        second.onPress = { presses.append(2) }
        let modifiers = cmdKey | optionKey | controlKey | shiftKey
        XCTAssertTrue(first.register(keyCode: kVK_F18, modifiers: modifiers))
        XCTAssertTrue(second.register(keyCode: kVK_F19, modifiers: modifiers))
        defer {
            first.unregister()
            second.unregister()
        }

        try send(identifier: 101)
        try send(identifier: 102)

        XCTAssertEqual(presses, [1, 2])
    }

    private func send(identifier: UInt32) throws {
        var event: EventRef?
        CreateEvent(nil, OSType(kEventClassKeyboard), UInt32(kEventHotKeyPressed), 0, 0, &event)
        let created = try XCTUnwrap(event)
        var hotKeyID = EventHotKeyID(signature: 0x4449_4354, id: identifier)
        SetEventParameter(
            created,
            EventParamName(kEventParamDirectObject),
            EventParamType(typeEventHotKeyID),
            MemoryLayout<EventHotKeyID>.size,
            &hotKeyID
        )
        SendEventToEventTarget(created, GetApplicationEventTarget())
    }
}
