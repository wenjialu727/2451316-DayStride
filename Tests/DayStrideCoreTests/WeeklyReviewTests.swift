import XCTest
@testable import DayStrideCore

/// 数据契约：WeeklyReview 与 ReviewSuggestion 的 Codable 往返。
final class WeeklyReviewTests: XCTestCase {

    // 15. WeeklyReview 与 ReviewSuggestion Codable 往返相等
    func testWeeklyReviewRoundTrip() throws {
        let review = WeeklyReview(
            headline: "本周共涉及 2 个科目，以下是复盘建议",
            suggestions: [
                ReviewSuggestion(kind: .maintainStreak, subject: nil, reason: "已连续打卡 8 天，建议保持当前节奏。"),
                ReviewSuggestion(kind: .reduceIntensity, subject: "数学", reason: "「数学」本周完成度 30%，低于 50%，建议下调练习强度。")
            ]
        )
        let data = try JSONEncoder().encode(review)
        let decoded = try JSONDecoder().decode(WeeklyReview.self, from: data)
        XCTAssertEqual(decoded, review)
        XCTAssertEqual(decoded.suggestions.count, 2)
        XCTAssertNil(decoded.suggestions[0].subject)
        XCTAssertEqual(decoded.suggestions[1].kind, .reduceIntensity)
    }

    func testSubjectStatRoundTrip() throws {
        let stat = SubjectStat(
            subject: "英语",
            plannedUnitCount: 4,
            checkedInUnitCount: 3,
            completionRate: 0.75
        )
        let data = try JSONEncoder().encode(stat)
        let decoded = try JSONDecoder().decode(SubjectStat.self, from: data)
        XCTAssertEqual(decoded, stat)
    }
}
