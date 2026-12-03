import XCTest
@testable import DayStrideCore

/// WeeklySummaryCalculator：7 天逐日完成度（含 nil 日）与整周汇总。
final class WeeklySummaryCalculatorTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func date(year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 8, minute: 0, second: 0))!
    }

    private func unit(id: UUID, subject: String) -> HabitUnit {
        HabitUnit(id: id, subject: subject, timeSlot: "08:00-10:00", intensity: 2)
    }

    private func checkIn(id: UUID, habitId: UUID, date: Date) -> CheckIn {
        CheckIn(id: id, habitId: habitId, date: date, text: "打卡", photoReference: nil, category: nil)
    }

    // 13. 周汇总对 7 天逐日给出完成度（含 nil 日）
    func testDailyCompletionRatesSevenEntriesWithNilDays() throws {
        let weekStart = date(year: 2026, month: 12, day: 7)
        let day0 = weekStart
        let day2 = calendar.date(byAdding: .day, value: 2, to: weekStart)!
        let math = unit(id: UUID(), subject: "数学")
        let english = unit(id: UUID(), subject: "英语")

        let plansByDay: [Date: [HabitUnit]] = [
            day0: [math],
            day2: [math, english]
        ]
        let checkIns = [
            checkIn(id: UUID(), habitId: math.id, date: day0),
            checkIn(id: UUID(), habitId: math.id, date: day2)
        ]

        let summary = WeeklySummaryCalculator.summarize(
            weekStart: weekStart,
            plansByDay: plansByDay,
            checkIns: checkIns,
            calendar: calendar
        )

        XCTAssertEqual(summary.dailyCompletionRates.count, 7)
        let dayZeroRate = try XCTUnwrap(summary.dailyCompletionRates[0])
        XCTAssertEqual(dayZeroRate, 1.0, accuracy: 1e-9)
        XCTAssertNil(summary.dailyCompletionRates[1])
        let dayTwoRate = try XCTUnwrap(summary.dailyCompletionRates[2])
        XCTAssertEqual(dayTwoRate, 0.5, accuracy: 1e-9)
        XCTAssertNil(summary.dailyCompletionRates[3])
        XCTAssertNil(summary.dailyCompletionRates[4])
        XCTAssertNil(summary.dailyCompletionRates[5])
        XCTAssertNil(summary.dailyCompletionRates[6])
    }

    // 14. 周汇总的有计划日数与已打卡数正确
    func testPlannedDayCountAndCheckedInTotal() {
        let weekStart = date(year: 2026, month: 12, day: 7)
        let day0 = weekStart
        let day2 = calendar.date(byAdding: .day, value: 2, to: weekStart)!
        let math = unit(id: UUID(), subject: "数学")
        let english = unit(id: UUID(), subject: "英语")

        let plansByDay: [Date: [HabitUnit]] = [
            day0: [math],
            day2: [math, english]
        ]
        let checkIns = [
            checkIn(id: UUID(), habitId: math.id, date: day0),
            checkIn(id: UUID(), habitId: math.id, date: day2)
        ]

        let summary = WeeklySummaryCalculator.summarize(
            weekStart: weekStart,
            plansByDay: plansByDay,
            checkIns: checkIns,
            calendar: calendar
        )

        XCTAssertEqual(summary.plannedDayCount, 2)
        XCTAssertEqual(summary.totalCheckedInUnitCount, 2)
    }
}
