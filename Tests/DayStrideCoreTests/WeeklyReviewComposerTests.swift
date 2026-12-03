import XCTest
@testable import DayStrideCore

/// WeeklyReviewComposer：确定性阈值建议、全局建议、截断顺序、headline 事实。
final class WeeklyReviewComposerTests: XCTestCase {

    private func stat(
        subject: String,
        planned: Int = 2,
        checkedIn: Int = 1,
        rate: Double
    ) -> SubjectStat {
        SubjectStat(
            subject: subject,
            plannedUnitCount: planned,
            checkedInUnitCount: checkedIn,
            completionRate: rate
        )
    }

    private func suggestion(
        _ review: WeeklyReview,
        for subject: String
    ) throws -> ReviewSuggestion {
        try XCTUnwrap(review.suggestions.first { $0.subject == subject })
    }

    // 1. 完成度低于 0.5 产出 reduceIntensity
    func testBelowHalfYieldsReduceIntensity() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "数学", rate: 0.3)],
            streakDays: 0
        )
        let item = try suggestion(review, for: "数学")
        XCTAssertEqual(item.kind, .reduceIntensity)
        XCTAssertEqual(item.subject, "数学")
    }

    // 2a. 完成度下界 0.5 产出 rerouteTimeSlot
    func testLowerBoundHalfYieldsReroute() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "数学", rate: 0.5)],
            streakDays: 0
        )
        let item = try suggestion(review, for: "数学")
        XCTAssertEqual(item.kind, .rerouteTimeSlot)
    }

    // 2b. 完成度 0.79 产出 rerouteTimeSlot
    func testJustBelowBoundaryYieldsReroute() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "英语", rate: 0.79)],
            streakDays: 0
        )
        let item = try suggestion(review, for: "英语")
        XCTAssertEqual(item.kind, .rerouteTimeSlot)
    }

    // 3. 完成度 0.8 且计划数 >= 3 产出 increaseIntensity
    func testHighRateWithManyUnitsYieldsIncrease() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "政治", planned: 3, checkedIn: 3, rate: 0.8)],
            streakDays: 0
        )
        let item = try suggestion(review, for: "政治")
        XCTAssertEqual(item.kind, .increaseIntensity)
    }

    // 4. 完成度 0.8 且计划数 < 3 产出 keepSteady
    func testHighRateWithFewUnitsYieldsKeepSteady() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "政治", planned: 2, checkedIn: 2, rate: 0.9)],
            streakDays: 0
        )
        let item = try suggestion(review, for: "政治")
        XCTAssertEqual(item.kind, .keepSteady)
    }

    // 5. streakDays >= 7 追加全局 maintainStreak 且 subject == nil
    func testLongStreakAppendsGlobalSuggestion() throws {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "数学", rate: 0.9)],
            streakDays: 7
        )
        let global = try XCTUnwrap(review.suggestions.first { $0.subject == nil })
        XCTAssertEqual(global.kind, .maintainStreak)
    }

    // 6. streakDays < 7 不追加全局建议
    func testShortStreakAppendsNoGlobalSuggestion() {
        let review = WeeklyReviewComposer.compose(
            subjectStats: [stat(subject: "数学", rate: 0.9)],
            streakDays: 6
        )
        XCTAssertNil(review.suggestions.first { $0.subject == nil })
    }

    // 7. 条数受 maxSuggestions 截断，且截断后仍含全局建议（全局优先）
    func testTruncationKeepsGlobalSuggestionFirst() {
        let stats = [
            stat(subject: "数学", rate: 0.2),
            stat(subject: "英语", rate: 0.6),
            stat(subject: "政治", rate: 0.9)
        ]
        let review = WeeklyReviewComposer.compose(
            subjectStats: stats,
            streakDays: 8,
            maxSuggestions: 2
        )
        XCTAssertEqual(review.suggestions.count, 2)
        XCTAssertEqual(review.suggestions.first?.kind, .maintainStreak)
        XCTAssertNil(review.suggestions.first?.subject)
    }

    // 8. subjectStats 为空时 headline 非空、suggestions 为空
    func testEmptyStatsYieldsEmptySuggestions() {
        let review = WeeklyReviewComposer.compose(subjectStats: [], streakDays: 10)
        XCTAssertFalse(review.headline.isEmpty)
        XCTAssertTrue(review.suggestions.isEmpty)
    }

    // 9. headline 中的科目数等于输入去重后的科目数
    func testHeadlineReportsDistinctSubjectCount() {
        let stats = [
            stat(subject: "数学", rate: 0.3),
            stat(subject: "数学", rate: 0.6),
            stat(subject: "英语", rate: 0.9)
        ]
        let review = WeeklyReviewComposer.compose(subjectStats: stats, streakDays: 0)
        XCTAssertTrue(review.headline.contains("2"), "headline 应含去重科目数 2：\(review.headline)")
        XCTAssertFalse(review.headline.contains("3"))
    }
}
