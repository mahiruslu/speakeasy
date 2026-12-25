import Carbon.HIToolbox
@testable import Dictation
import XCTest

@MainActor
final class PasteInjectorTests: XCTestCase {
    func testFindsPhysicalKeyThatTypesVInEachLayout() throws {
        let expected = [
            "US": kVK_ANSI_V,
            "Turkish-QWERTY-PC": kVK_ANSI_V,
            "Turkish": kVK_ANSI_C,
            "Dvorak": kVK_ANSI_Period
        ]
        for (layout, keyCode) in expected {
            let source = try inputSource("com.apple.keylayout.\(layout)")
            XCTAssertEqual(PasteInjector.keyCode(for: "v", in: source), CGKeyCode(keyCode), layout)
        }
    }

    private func inputSource(_ identifier: String) throws -> TISInputSource {
        let filter = [kTISPropertyInputSourceID as String: identifier] as CFDictionary
        let list = TISCreateInputSourceList(filter, true)?.takeRetainedValue() as? [TISInputSource]
        return try XCTUnwrap(list?.first, identifier)
    }
}
