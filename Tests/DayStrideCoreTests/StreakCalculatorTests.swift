import XCTest
@testable import DayStrideCore

/// StreakCalculator：连续有打卡的日历日天数，终点当日无打卡从其前一天起数。
final class StreakCalculatorTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func date(year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 9, minute: 0, second: 0))!
    }

    private func checkIn(year: Int, month: Int, day: Int) -> CheckIn {
        CheckIn(id: UUID(), habitId: UUID(), date: date(year: year, month: month, day: day), text: "打卡", photoReference: nil, category: nil)
    }

    private func streak(endingOn end: Date, checkIns: [CheckIn]) -> Int {
        StreakCalculator.streak(endingOn: end, checkIns: checkIns, calendar: calendar)
    }

    // 9. 打卡连续 3 天（含终点日）streak = 3
    func testThreeConsecutiveDaysIncludingEnd() {
        let end = date(year: 2026, month: 12, day: 5)
        let checkIns = [
            checkIn(year: 2026, month: 12, day: 5),
            checkIn(year: 2026, month: 12, day: 4),
            checkIn(year: 2026, month: 12, day: 3)
        ]
        XCTAssertEqual(streak(endingOn: end, checkIns: checkIns), 3)
    }

    // 10. 终点日未打卡但前两天连续，streak = 2（从终点前一天数）
    func testEndDayNotCheckedCountsFromPreviousDay() {
        let end = date(year: 2026, month: 12, day: 5)
        let checkIns = [
            checkIn(year: 2026, month: 12, day: 4),
            checkIn(year: 2026, month: 12, day: 3)
        ]
        XCTAssertEqual(streak(endingOn: end, checkIns: checkIns), 2)
    }

    // 11. 无任何打卡 streak = 0
    func testNoCheckInsReturnsZero() {
        let end = date(year: 2026, month: 12, day: 5)
        XCTAssertEqual(streak(endingOn: end, checkIns: []), 0)
    }

    // 12. 断档一天后 streak 重新起算
    func testOneDayGapResetsStreak() {
        let end = date(year: 2026, month: 12, day: 5)
        // 终点日（12/5）无打卡；12/4 有，12/3 无，12/2 有 → 从 12/4 往回数遇 12/3 断档，streak = 1
        let checkIns = [
            checkIn(year: 2026, month: 12, day: 4),
            checkIn(year: 2026, month: 12, day: 2)
        ]
        XCTAssertEqual(streak(endingOn: end, checkIns: checkIns), 1)
    }
}
