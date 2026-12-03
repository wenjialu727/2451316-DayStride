import XCTest
@testable import DayStrideCore

/// CheckInHistoryBuilder：空态、按天倒序、组内时间倒序、科目回填与天数上限。
final class CheckInHistoryBuilderTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }()

    private func date(day: Int, hour: Int, minute: Int = 0) -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = day
        components.hour = hour
        components.minute = minute
        return calendar.date(from: components)!
    }

    private func checkIn(habitId: UUID = UUID(), at date: Date, text: String = "完成") -> CheckIn {
        CheckIn(
            id: UUID(),
            habitId: habitId,
            date: date,
            text: text,
            photoReference: nil,
            category: nil
        )
    }

    // 1. 空输入返回空数组
    func testEmptyInputReturnsNoDays() {
        let days = CheckInHistoryBuilder.build(
            checkIns: [],
            plansByDay: [:],
            calendar: calendar
        )
        XCTAssertTrue(days.isEmpty)
    }

    // 2. 跨两天按天倒序
    func testDaysAreDescending() throws {
        let days = CheckInHistoryBuilder.build(
            checkIns: [
                checkIn(at: date(day: 2, hour: 10)),
                checkIn(at: date(day: 3, hour: 9))
            ],
            plansByDay: [:],
            calendar: calendar
        )

        XCTAssertEqual(days.count, 2)
        let first = try XCTUnwrap(days.first)
        XCTAssertEqual(first.id, calendar.startOfDay(for: date(day: 3, hour: 9)))
        let second = try XCTUnwrap(days.last)
        XCTAssertEqual(second.id, calendar.startOfDay(for: date(day: 2, hour: 10)))
    }

    // 3. 同一天组内按时间倒序
    func testEntriesWithinADayAreDescending() throws {
        let days = CheckInHistoryBuilder.build(
            checkIns: [
                checkIn(at: date(day: 3, hour: 8, minute: 10)),
                checkIn(at: date(day: 3, hour: 21, minute: 30)),
                checkIn(at: date(day: 3, hour: 13, minute: 0))
            ],
            plansByDay: [:],
            calendar: calendar
        )

        XCTAssertEqual(days.count, 1)
        let entries = try XCTUnwrap(days.first).entries
        XCTAssertEqual(entries.count, 3)
        XCTAssertEqual(entries[0].checkedAt, date(day: 3, hour: 21, minute: 30))
        XCTAssertEqual(entries[1].checkedAt, date(day: 3, hour: 13, minute: 0))
        XCTAssertEqual(entries[2].checkedAt, date(day: 3, hour: 8, minute: 10))
    }

    // 4. 科目按当天计划回填，找不到时用占位文案
    func testSubjectIsResolvedFromPlanWithFallback() throws {
        let unitId = UUID()
        let day = date(day: 3, hour: 9)
        let unit = HabitUnit(id: unitId, subject: "编译原理", timeSlot: "上午", intensity: 30)
        let planKey = calendar.startOfDay(for: day)

        let days = CheckInHistoryBuilder.build(
            checkIns: [
                checkIn(habitId: unitId, at: date(day: 3, hour: 21)),
                checkIn(habitId: UUID(), at: date(day: 3, hour: 10))
            ],
            plansByDay: [planKey: [unit]],
            calendar: calendar
        )

        let entries = try XCTUnwrap(days.first).entries
        XCTAssertEqual(entries.count, 2)
        // entries[0] 是 21:00 那条（计划内，科目「编译原理」），entries[1] 是 10:00 那条（无计划，走占位）。
        XCTAssertEqual(entries[0].subject, "编译原理")
        XCTAssertEqual(entries[1].subject, CheckInHistoryBuilder.fallbackSubject)
    }

    // 5. limit 只保留最近几天
    func testLimitKeepsMostRecentDays() throws {
        let days = CheckInHistoryBuilder.build(
            checkIns: [
                checkIn(at: date(day: 2, hour: 10)),
                checkIn(at: date(day: 3, hour: 10))
            ],
            plansByDay: [:],
            calendar: calendar,
            limit: 1
        )

        XCTAssertEqual(days.count, 1)
        let only = try XCTUnwrap(days.first)
        XCTAssertEqual(only.id, calendar.startOfDay(for: date(day: 3, hour: 10)))
    }
}
