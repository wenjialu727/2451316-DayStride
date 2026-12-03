import XCTest
@testable import DayStrideCore

/// PlanAdjuster：只调整 intensity，±1 且夹在 1...3，身份与顺序不变。
final class PlanAdjusterTests: XCTestCase {

    private func stat(subject: String, planned: Int = 2, rate: Double) -> SubjectStat {
        SubjectStat(
            subject: subject,
            plannedUnitCount: planned,
            checkedInUnitCount: 1,
            completionRate: rate
        )
    }

    private func unit(subject: String, intensity: Int, timeSlot: String = "08:00-10:00") -> HabitUnit {
        HabitUnit(subject: subject, timeSlot: timeSlot, intensity: intensity)
    }

    // 10. 低完成度科目强度减 1
    func testLowCompletionLowersIntensity() throws {
        let plan = [unit(subject: "数学", intensity: 2)]
        let adjusted = PlanAdjuster.adjust(plan: plan, stats: [stat(subject: "数学", rate: 0.3)])
        let first = try XCTUnwrap(adjusted.first)
        XCTAssertEqual(first.intensity, 1)
    }

    // 11. 高完成度科目强度加 1
    func testHighCompletionRaisesIntensity() throws {
        let plan = [unit(subject: "英语", intensity: 2)]
        let adjusted = PlanAdjuster.adjust(
            plan: plan,
            stats: [stat(subject: "英语", planned: 4, rate: 0.9)]
        )
        let first = try XCTUnwrap(adjusted.first)
        XCTAssertEqual(first.intensity, 3)
    }

    // 12. 强度不会被降到 0 以下（intensity 1 时保持 1）
    func testIntensityNeverBelowOne() throws {
        let plan = [unit(subject: "数学", intensity: 1)]
        let adjusted = PlanAdjuster.adjust(plan: plan, stats: [stat(subject: "数学", rate: 0.1)])
        let first = try XCTUnwrap(adjusted.first)
        XCTAssertEqual(first.intensity, 1)
    }

    // 13. 强度不会被升到 4（intensity 3 时保持 3）
    func testIntensityNeverAboveThree() throws {
        let plan = [unit(subject: "英语", intensity: 3)]
        let adjusted = PlanAdjuster.adjust(
            plan: plan,
            stats: [stat(subject: "英语", planned: 5, rate: 0.95)]
        )
        let first = try XCTUnwrap(adjusted.first)
        XCTAssertEqual(first.intensity, 3)
    }

    // 14. 无对应统计的单元原样保留，且 id/subject/timeSlot/顺序均不变
    func testUnmatchedUnitPreservedAndOrderStable() {
        let math = unit(subject: "数学", intensity: 2, timeSlot: "08:00-10:00")
        let art = unit(subject: "美术", intensity: 2, timeSlot: "14:00-15:00")
        let english = unit(subject: "英语", intensity: 2, timeSlot: "19:00-20:00")
        let plan = [math, art, english]

        let adjusted = PlanAdjuster.adjust(
            plan: plan,
            stats: [
                stat(subject: "数学", rate: 0.2),
                stat(subject: "英语", planned: 4, rate: 0.9)
            ]
        )

        XCTAssertEqual(adjusted.count, 3)
        XCTAssertEqual(adjusted.map { $0.id }, plan.map { $0.id })
        XCTAssertEqual(adjusted[1], art)
        XCTAssertEqual(adjusted[1].intensity, 2)
        XCTAssertEqual(adjusted[1].subject, "美术")
        XCTAssertEqual(adjusted[1].timeSlot, "14:00-15:00")
        XCTAssertEqual(adjusted[0].intensity, 1)
        XCTAssertEqual(adjusted[2].intensity, 3)
        XCTAssertEqual(adjusted[0].subject, "数学")
        XCTAssertEqual(adjusted[2].subject, "英语")
    }
}
