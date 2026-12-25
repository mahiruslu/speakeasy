@testable import DictationKit
import XCTest

final class TextPostProcessorTests: XCTestCase {
    func testStandaloneCommandsBreakLines() {
        assertCommands([
            "Merhaba. Yeni satır. Nasılsın?": "Merhaba.\nNasılsın?",
            "Merhaba, yeni satır, nasılsın?": "Merhaba\nnasılsın?",
            "Giriş. Yeni paragraf. Gelişme.": "Giriş.\n\nGelişme.",
            "Hello. New line. Bye.": "Hello.\nBye.",
            "Bir. Yeni satır. Yeni satır. İki.": "Bir.\n\nİki."
        ])
    }

    func testCommandWordsInsideASentenceAreKept() {
        assertCommands([
            "Tabloya yeni satır ekledim.": "Tabloya yeni satır ekledim.",
            "Yeni satır eklemek lazım.": "Yeni satır eklemek lazım.",
            "Lütfen bunu sil ve devam et.": "Lütfen bunu sil ve devam et."
        ])
    }

    func testDeleteCommandRemovesThePreviousSentence() {
        assertCommands([
            "İlk cümle. Yanlış cümle. Bunu sil. Son cümle.": "İlk cümle. Son cümle.",
            "Yanlış cümle, bunu sil.": "",
            "Bunu sil.": "",
            "One. Two. Scratch that.": "One."
        ])
    }

    func testCommandsCanBeTurnedOff() {
        let processor = TextPostProcessor(replacements: [], areVoiceCommandsEnabled: false)
        XCTAssertEqual(processor.process("Bir. Yeni satır. İki."), "Bir. Yeni satır. İki.")
    }

    func testReplacementsMatchWholeWordsAndKeepSuffixes() {
        let processor = TextPostProcessor(
            replacements: [
                TextReplacement(heard: "klod", written: "Claude"),
                TextReplacement(heard: "bag fix", written: "bug fix"),
                TextReplacement(heard: "", written: "x")
            ],
            areVoiceCommandsEnabled: true
        )
        XCTAssertEqual(processor.process("Klod'a sor, bag fix yap."), "Claude'a sor, bug fix yap.")
        XCTAssertEqual(processor.process("Klodya geldi."), "Klodya geldi.")
    }

    func testReplacementTextIsLiteral() {
        let processor = TextPostProcessor(
            replacements: [TextReplacement(heard: "fiyat", written: "$1")], areVoiceCommandsEnabled: false
        )
        XCTAssertEqual(processor.process("fiyat"), "$1")
    }

    func testSubtitleCreditHallucinationIsDropped() {
        let processor = TextPostProcessor(replacements: [], areVoiceCommandsEnabled: false)
        XCTAssertEqual(processor.process("Altyazı M.K."), "")
        XCTAssertEqual(processor.process("Altyazı ekledim."), "Altyazı ekledim.")
    }

    private func assertCommands(_ cases: [String: String]) {
        let processor = TextPostProcessor(replacements: [], areVoiceCommandsEnabled: true)
        for (input, expected) in cases {
            XCTAssertEqual(processor.process(input), expected, input)
        }
    }
}
