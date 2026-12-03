import XCTest
@testable import DayStrideCore

/// TemplateFallbackProvider：三种完成度情境、空输入拒绝、长度上限、无 emoji。
final class TemplateFallbackProviderTests: XCTestCase {

    private let provider = TemplateFallbackProvider()

    private func context(rate: Double?) -> CompanionContext {
        CompanionContext(
            todayCompletionRate: rate,
            streakDays: 2,
            plannedUnitCount: 2,
            checkedInUnitCount: 1,
            recentSubjects: ["数学"]
        )
    }

    private func respond(rate: Double?, message: String = "今天有点累") async throws -> CompanionReply {
        try await provider.respond(to: context(rate: rate), userMessage: message)
    }

    // 7. 完成度 1.0：含「全部」，且不出现「完成 0」
    func testFullCompletionMentionsAllAndNoZeroClaim() async throws {
        let reply = try await respond(rate: 1.0)
        XCTAssertTrue(reply.text.contains("全部"))
        XCTAssertFalse(reply.text.contains("完成 0"))
        XCTAssertEqual(reply.layer, .template)
        XCTAssertTrue(reply.isFallback)
    }

    // 8. 完成度 0.0：不出现「全部完成」
    func testZeroCompletionDoesNotClaimAllDone() async throws {
        let reply = try await respond(rate: 0.0)
        XCTAssertFalse(reply.text.contains("全部完成"))
        XCTAssertEqual(reply.layer, .template)
        XCTAssertTrue(reply.isFallback)
    }

    // 9. 完成度 nil：不包含任何数字与百分号
    func testNilCompletionHasNoNumbersOrPercent() async throws {
        let reply = try await respond(rate: nil)
        XCTAssertNil(reply.text.range(of: "[0-9]", options: .regularExpression))
        XCTAssertFalse(reply.text.contains("%"))
        XCTAssertEqual(reply.layer, .template)
        XCTAssertTrue(reply.isFallback)
    }

    // 10. 全空格 userMessage 抛 emptyOutput
    func testWhitespaceOnlyMessageThrowsEmptyOutput() async {
        do {
            _ = try await respond(rate: 1.0, message: "   \n\t ")
            XCTFail("预期抛出 emptyOutput")
        } catch {
            XCTAssertEqual(error as? ProviderError, .emptyOutput)
        }
    }

    // 11. 长 userMessage 下输出长度不超过 200 字
    func testLongMessageYieldsBoundedOutput() async throws {
        let longMessage = String(repeating: "今天有点累但还是想把计划里的题刷完", count: 50)
        let reply = try await respond(rate: 0.5, message: longMessage)
        XCTAssertLessThanOrEqual(reply.text.count, 200)
        XCTAssertFalse(reply.text.isEmpty)
    }

    // 13. 输出不含 emoji（按 Unicode 标量属性与常见区间断言）
    func testOutputContainsNoEmoji() async throws {
        let emojiRanges: [ClosedRange<UInt32>] = [
            0x1F000...0x1FAFF,
            0x2600...0x27BF,
            0xFE00...0xFE0F
        ]
        let rates: [Double?] = [1.0, 0.0, 0.5, nil]
        for rate in rates {
            let reply = try await respond(rate: rate)
            for scalar in reply.text.unicodeScalars {
                XCTAssertFalse(scalar.properties.isEmojiPresentation, "发现 emoji 标量: \(scalar)")
                XCTAssertFalse(
                    emojiRanges.contains { $0.contains(scalar.value) },
                    "发现 emoji 区间标量: \(scalar)"
                )
            }
        }
    }
}
