import XCTest
import UIKit
import Display
import TelegramCore
import TelegramPresentationData
@testable import TextFormat

// A code block is copied by tapping it: `ChatMessageTextBubbleContentNode.tapActionAtPoint` reads the value of
// `TelegramTextAttributes.Pre` and hands it to `.copy(pre)`. That attribute must therefore carry the WHOLE block, on
// every one of its lines — otherwise the clipboard gets a fragment, which is what happened while the `.Pre` case
// applied only fonts and a blockquote run and the tap fell through to the blockquote branch.
final class StringWithAppliedEntitiesPreCopyTests: XCTestCase {
    private func apply(_ text: String, _ entities: [MessageTextEntity]) -> NSAttributedString {
        return stringWithAppliedEntities(text, entities: entities, baseColor: .black, linkColor: .blue, codeBlockTitleColor: .red, codeBlockAccentColor: .red, codeBlockBackgroundColor: .gray, baseFont: Font.regular(17.0), linkFont: Font.regular(17.0), boldFont: Font.bold(17.0), italicFont: Font.italic(17.0), boldItalicFont: Font.semiboldItalic(17.0), fixedFont: Font.monospace(17.0), blockQuoteFont: Font.regular(16.0), message: nil, adjustQuoteFontSize: true)
    }

    private func copiedText(_ string: NSAttributedString, at index: Int) -> String? {
        return string.attribute(NSAttributedString.Key(rawValue: TelegramTextAttributes.Pre), at: index, effectiveRange: nil) as? String
    }

    // The tap can land on any line of the block; every one of them must yield the whole block.
    func testEveryLineOfABlockCarriesTheWholeBlock() {
        let body = "AAA111\nBBB222"
        let string = self.apply(body, [MessageTextEntity(range: 0 ..< 13, type: .Pre(language: nil))])
        XCTAssertEqual(self.copiedText(string, at: 0), body)
        XCTAssertEqual(self.copiedText(string, at: 7), body)
        XCTAssertEqual(self.copiedText(string, at: 12), body)
    }

    // The shape that used to lose its head: prose, then a block at the end of the same message.
    func testABlockAfterProseCopiesItsOwnTextOnly() {
        let body = "AAA111\nBBB222"
        let text = "head then:\n" + body
        let string = self.apply(text, [MessageTextEntity(range: 11 ..< 24, type: .Pre(language: nil))])
        XCTAssertEqual(self.copiedText(string, at: 11), body)
        XCTAssertEqual(self.copiedText(string, at: 23), body)
        XCTAssertNil(self.copiedText(string, at: 3), "prose must not carry a code-block value")
    }

    // A language title must not change what is copied, and it must not leak into the value.
    func testALanguageTitleDoesNotChangeTheCopiedText() {
        let body = "AAA111\nBBB222"
        let string = self.apply(body, [MessageTextEntity(range: 0 ..< 13, type: .Pre(language: "shell"))])
        XCTAssertEqual(self.copiedText(string, at: 7), body)
    }

    // Inline code keeps its own attribute: a block and a span in one message must not be confused.
    func testInlineCodeAndABlockKeepSeparateValues() {
        let text = "run `ls -la` now\nAAA111\nBBB222"
        let string = self.apply(text, [
            MessageTextEntity(range: 4 ..< 12, type: .Code),
            MessageTextEntity(range: 17 ..< 30, type: .Pre(language: nil))
        ])
        XCTAssertEqual(self.copiedText(string, at: 18), "AAA111\nBBB222")
        XCTAssertEqual(string.attribute(NSAttributedString.Key(rawValue: TelegramTextAttributes.Code), at: 5, effectiveRange: nil) as? String, "ls -la")
        XCTAssertNil(self.copiedText(string, at: 5), "an inline span is not a block")
    }
}
