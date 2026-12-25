@testable import DictationKit
import XCTest

final class DecodingPromptTests: XCTestCase {
    func testTurkishPromptEndsWithTheUsersTerms() throws {
        let prompt = try XCTUnwrap(DecodingPrompt.text(languageCode: "tr", terms: ["Claude", " ", "backend"]))
        XCTAssertTrue(prompt.hasSuffix(" Claude, backend."))
    }

    func testTurkishIsPromptedWithoutTermsAndOtherLanguagesAreNot() {
        XCTAssertNotNil(DecodingPrompt.text(languageCode: "tr", terms: []))
        XCTAssertNil(DecodingPrompt.text(languageCode: "en", terms: ["Claude"]))
    }

    func testTermCountIsLimited() throws {
        let terms = (1...500).map { "t\($0)" }
        let prompt = try XCTUnwrap(DecodingPrompt.text(languageCode: "tr", terms: terms))
        XCTAssertTrue(prompt.contains("t\(Vocabulary.maximumPromptTerms)."))
        XCTAssertFalse(prompt.contains("t\(Vocabulary.maximumPromptTerms + 1)"))
    }
}
