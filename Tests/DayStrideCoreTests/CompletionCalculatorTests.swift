import XCTest
@testable import DayStrideCore

/// 完成度计算：按日历日归属、去重、非计划排除、无计划 nil、结果区间 0–1。
final class CompletionCalculatorTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func date(year: Int, month: Int, day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 0, second: 0))!
    }

    private func makeUnit(id: UUID = UUID()) -> HabitUnit {
        HabitUnit(id: id, subject: "数学", timeSlot: "08:00-10:00", intensity: 2)
    }

    private func makeCheckIn(habitId: UUID, date: Date) -> CheckIn {
        CheckIn(id: UUID(), habitId: habitId, date: date, text: "打卡", photoReference: nil, category: nil)
    }

    private func rate(
        forDay day: Date,
        plannedUnits: [HabitUnit],
        checkIns: [CheckIn]
    ) -> Double? {
        CompletionCalculator.completionRate(
            forDay: day,
            plannedUnits: plannedUnits,
            checkIns: checkIns,
            calendar: calendar
        )
    }

    // 1. 全部单元已打卡，完成度 = 1.0
    func testAllUnitsCheckedInReturnsOne() {
        let unitA = makeUnit()
        let unitB = makeUnit()
        let day = date(year: 2026, month: 12, day: 2)
        let checkIns = [
            makeCheckIn(habitId: unitA.id, date: day),
            makeCheckIn(habitId: unitB.id, date: day)
        ]
        XCTAssertEqual(rate(forDay: day, plannedUnits: [unitA, unitB], checkIns: checkIns), 1.0, accuracy: 1e-9)
    }

    // 2. 计划 2 个单元打卡 1 个，完成度 = 0.5
    func testHalfCheckedInReturnsHalf() {
        let unitA = makeUnit()
        let unitB = makeUnit()
        let day = date(year: 2026, month: 12, day: 2)
        let checkIns = [makeCheckIn(habitId: unitA.id, date: day)]
        XCTAssertEqual(rate(forDay: day, plannedUnits: [unitA, unitB], checkIns: checkIns), 0.5, accuracy: 1e-9)
    }

    // 3. 有计划但零打卡，完成度 = 0.0
    func testPlannedButNoCheckInReturnsZero() {
        let unitA = makeUnit()
        let unitB = makeUnit()
        let day = date(year: 2026, month: 12, day: 2)
        XCTAssertEqual(rate(forDay: day, plannedUnits: [unitA, unitB], checkIns: []), 0.0, accuracy: 1e-9)
    }

    // 4. 当日无计划，返回 nil
    func testNoPlannedUnitsReturnsNil() {
        let day = date(year: 2026, month: 12, day: 2)
        let unitA = makeUnit()
        let checkIns = [makeCheckIn(habitId: unitA.id, date: day)]
        XCTAssertNil(rate(forDay: day, plannedUnits: [], checkIns: checkIns))
    }

    // 5. 前一天打卡不计入今天（跨日归属）
    func testPreviousDayCheckInExcluded() {
        let unitA = makeUnit()
        let today = date(year: 2026, month: 12, day: 2)
        let yesterday = date(year: 2026, month: 12, day: 1)
        let checkIns = [makeCheckIn(habitId: unitA.id, date: yesterday)]
        XCTAssertEqual(rate(forDay: today, plannedUnits: [unitA], checkIns: checkIns), 0.0, accuracy: 1e-9)
    }

    // 6. 同一单元当日重复打卡只计一次
    func testDuplicateCheckInCountsOnce() {
        let unitA = makeUnit()
        let day = date(year: 2026, month: 12, day: 2)
        let checkIns = [
            makeCheckIn(habitId: unitA.id, date: day),
            makeCheckIn(habitId: unitA.id, date: day)
        ]
        XCTAssertEqual(rate(forDay: day, plannedUnits: [unitA], checkIns: checkIns), 1.0, accuracy: 1e-9)
    }

    // 7. 不在计划中的 habitId 的打卡不计入
    func testUnplannedHabitIdExcluded() {
        let unitA = makeUnit()
        let other = makeUnit()
        let day = date(year: 2026, month: 12, day: 2)
        let checkIns = [makeCheckIn(habitId: other.id, date: day)]
        XCTAssertEqual(rate(forDay: day, plannedUnits: [unitA], checkIns: checkIns), 0.0, accuracy: 1e-9)
    }

    // 15. 日历日比较跨月边界（12/31 与 1/1 视为不同日）
    func testCrossMonthBoundaryTreatedAsDifferentDays() {
        let unitA = makeUnit()
        let janFirst = date(year: 2027, month: 1, day: 1)
        let decLast = date(year: 2026, month: 12, day: 31)
        let checkIns = [makeCheckIn(habitId: unitA.id, date: decLast)]
        XCTAssertEqual(rate(forDay: janFirst, plannedUnits: [unitA], checkIns: checkIns), 0.0, accuracy: 1e-9)
    }
}
