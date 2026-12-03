import XCTest
@testable import DayStrideCore

/// TextExcerptBuilder：空输入、置信度排序、行数上限与字数截断。
final class TextExcerptBuilderTests: XCTestCase {

    // 1. 空数组返回 nil
    func testEmptyLinesReturnNil() {
        XCTAssertNil(TextExcerptBuilder.excerpt(from: []))
    }

    // 2. 全是空白与换行返回 nil
    func testWhitespaceOnlyLinesReturnNil() {
        let lines = [
            RecognizedLine(text: "   ", confidence: 0.9),
            RecognizedLine(text: "\n\n", confidence: 0.8),
            RecognizedLine(text: "\t", confidence: 0.7)
        ]
        XCTAssertNil(TextExcerptBuilder.excerpt(from: lines))
    }

    // 3. 三行输入只取置信度最高的两行，按置信度降序连接
    func testHighestConfidenceLinesAreJoinedInOrder() throws {
        let lines = [
            RecognizedLine(text: "第三行", confidence: 0.4),
            RecognizedLine(text: "第一行", confidence: 0.9),
            RecognizedLine(text: "第二行", confidence: 0.6)
        ]

        let excerpt = try XCTUnwrap(TextExcerptBuilder.excerpt(from: lines))
        XCTAssertEqual(excerpt, "第一行、第二行")
        XCTAssertFalse(excerpt.hasSuffix("…"))
    }

    // 4. 单行超过 40 字截断为 40 字加省略号
    func testLongLineIsTruncatedWithEllipsis() throws {
        let longText = String(repeating: "学", count: 60)
        let lines = [RecognizedLine(text: longText, confidence: 0.9)]

        let excerpt = try XCTUnwrap(TextExcerptBuilder.excerpt(from: lines))
        XCTAssertEqual(excerpt.count, 41)
        XCTAssertTrue(excerpt.hasSuffix("…"))
    }

    // 5. 恰好 40 字不加省略号
    func testExactLimitKeepsTextWithoutEllipsis() throws {
        let exactText = String(repeating: "学", count: 40)
        let lines = [RecognizedLine(text: exactText, confidence: 0.9)]

        let excerpt = try XCTUnwrap(TextExcerptBuilder.excerpt(from: lines))
        XCTAssertEqual(excerpt.count, 40)
        XCTAssertFalse(excerpt.hasSuffix("…"))
    }
}
