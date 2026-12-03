import XCTest
@testable import DayStrideCore

/// WeekStatsBuilder：窗口汇总、去重口径、边界、排序与汇总完成度。
final class WeekStatsBuilderTests: XCTestCase {

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
        return calendar
    }()

    /// 取固定日期的正午时刻：内存计划存储以 `Calendar.current` 的 startOfDay 作键，
    /// 正午可保证键与查询日在常见运行环境时区下都落在同一上海日历日。
    private func noon(year: Int, month: Int, day: Int) throws -> Date {
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = day
        components.hour = 12
        return try XCTUnwrap(calendar.date(from: components))
    }

    private func date(_ base: Date, dayOffset: Int) throws -> Date {
        try XCTUnwrap(calendar.date(byAdding: .day, value: dayOffset, to: base))
    }

    private func unit(subject: String, timeSlot: String = "上午", intensity: Int = 2) throws -> HabitUnit {
        try PlanValidator.validate(subject: subject, timeSlot: timeSlot, intensity: intensity)
    }

    private func makeCheckIn(habitId: UUID, date: Date) -> CheckIn {
        CheckIn(habitId: habitId, date: date, text: "完成")
    }

    private func stats(
        plans: InMemoryHabitPlanStore,
        checkIns: InMemoryCheckInStore,
        endingOn day: Date,
        windowDays: Int = WeekStatsBuilder.defaultWindowDays
    ) -> [SubjectStat] {
        WeekStatsBuilder.subjectStats(
            plans: plans,
            checkIns: checkIns,
            endingOn: day,
            windowDays: windowDays,
            calendar: calendar
        )
    }

    // 1. 无计划无打卡：返回空统计
    func testEmptyStoresProduceNoStats() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)

        XCTAssertTrue(stats(plans: plans, checkIns: checkIns, endingOn: today).isEmpty)
    }

    // 2. 单日 3 单元打卡 2 个
    func testSingleDayPartialCompletion() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)

        let units = [
            try unit(subject: "数学", timeSlot: "早晨"),
            try unit(subject: "数学", timeSlot: "上午"),
            try unit(subject: "数学", timeSlot: "晚上")
        ]
        plans.setPlan(units, forDay: today)
        try checkIns.append(makeCheckIn(habitId: units[0].id, date: today))
        try checkIns.append(makeCheckIn(habitId: units[1].id, date: today))

        let result = stats(plans: plans, checkIns: checkIns, endingOn: today)
        XCTAssertEqual(result.count, 1)
        let stat = try XCTUnwrap(result.first)
        XCTAssertEqual(stat.subject, "数学")
        XCTAssertEqual(stat.plannedUnitCount, 3)
        XCTAssertEqual(stat.checkedInUnitCount, 2)
        XCTAssertEqual(stat.completionRate, 2.0 / 3.0, accuracy: 1e-9)
    }

    // 3. 跨两日同科目：3 + 3 计划、2 + 3 打卡
    func testTwoDaysAggregatePerSubject() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)
        let yesterday = try date(today, dayOffset: -1)

        let todayUnits = [
            try unit(subject: "英语", timeSlot: "早晨"),
            try unit(subject: "英语", timeSlot: "上午"),
            try unit(subject: "英语", timeSlot: "晚上")
        ]
        let yesterdayUnits = [
            try unit(subject: "英语", timeSlot: "早晨"),
            try unit(subject: "英语", timeSlot: "上午"),
            try unit(subject: "英语", timeSlot: "晚上")
        ]
        plans.setPlan(todayUnits, forDay: today)
        plans.setPlan(yesterdayUnits, forDay: yesterday)

        try checkIns.append(makeCheckIn(habitId: todayUnits[0].id, date: today))
        try checkIns.append(makeCheckIn(habitId: todayUnits[1].id, date: today))
        for unit in yesterdayUnits {
            try checkIns.append(makeCheckIn(habitId: unit.id, date: yesterday))
        }

        let result = stats(plans: plans, checkIns: checkIns, endingOn: today)
        let stat = try XCTUnwrap(result.first)
        XCTAssertEqual(result.count, 1)
        XCTAssertEqual(stat.plannedUnitCount, 6)
        XCTAssertEqual(stat.checkedInUnitCount, 5)
        XCTAssertEqual(stat.completionRate, 5.0 / 6.0, accuracy: 1e-9)
    }

    // 4. 同一单元同日重复打卡只算一次
    func testDuplicateCheckInForSameUnitCountsOnce() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)

        let onlyUnit = try unit(subject: "数学")
        plans.setPlan([onlyUnit], forDay: today)
        try checkIns.append(makeCheckIn(habitId: onlyUnit.id, date: today))
        try checkIns.append(makeCheckIn(habitId: onlyUnit.id, date: today))

        let stat = try XCTUnwrap(stats(plans: plans, checkIns: checkIns, endingOn: today).first)
        XCTAssertEqual(stat.plannedUnitCount, 1)
        XCTAssertEqual(stat.checkedInUnitCount, 1)
        XCTAssertEqual(stat.completionRate, 1.0, accuracy: 1e-9)
    }

    // 5. 不属于计划的 habitId 打卡不计入
    func testCheckInOutsidePlanIsIgnored() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)

        let onlyUnit = try unit(subject: "数学")
        plans.setPlan([onlyUnit], forDay: today)
        try checkIns.append(makeCheckIn(habitId: UUID(), date: today))

        let stat = try XCTUnwrap(stats(plans: plans, checkIns: checkIns, endingOn: today).first)
        XCTAssertEqual(stat.plannedUnitCount, 1)
        XCTAssertEqual(stat.checkedInUnitCount, 0)
        XCTAssertEqual(stat.completionRate, 0.0, accuracy: 1e-9)
    }

    // 6. 窗口边界：windowDays == 2 时第三天以前的计划不计入
    func testWindowBoundsAggregation() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)

        plans.setPlan([try unit(subject: "数学", timeSlot: "早晨")], forDay: today)
        plans.setPlan([try unit(subject: "数学", timeSlot: "上午")], forDay: try date(today, dayOffset: -1))
        plans.setPlan([try unit(subject: "数学", timeSlot: "晚上")], forDay: try date(today, dayOffset: -2))

        let narrow = try XCTUnwrap(stats(plans: plans, checkIns: checkIns, endingOn: today, windowDays: 2).first)
        XCTAssertEqual(narrow.plannedUnitCount, 2)

        let wide = try XCTUnwrap(stats(plans: plans, checkIns: checkIns, endingOn: today, windowDays: 3).first)
        XCTAssertEqual(wide.plannedUnitCount, 3)
    }

    // 7. 多科目按 completionRate 升序，相同则按 subject 升序
    func testOrderingByRateThenSubject() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)
        let yesterday = try date(today, dayOffset: -1)

        let todayUnits = [
            try unit(subject: "专业课", timeSlot: "早晨"),
            try unit(subject: "数学", timeSlot: "早晨"),
            try unit(subject: "英语", timeSlot: "早晨"),
            try unit(subject: "英语", timeSlot: "上午")
        ]
        let yesterdayUnits = [
            try unit(subject: "数学", timeSlot: "上午"),
            try unit(subject: "英语", timeSlot: "晚上"),
            try unit(subject: "英语", timeSlot: "早晨", intensity: 3)
        ]
        plans.setPlan(todayUnits, forDay: today)
        plans.setPlan(yesterdayUnits, forDay: yesterday)

        try checkIns.append(makeCheckIn(habitId: todayUnits[1].id, date: today))
        try checkIns.append(makeCheckIn(habitId: todayUnits[2].id, date: today))
        try checkIns.append(makeCheckIn(habitId: yesterdayUnits[1].id, date: yesterday))

        let result = stats(plans: plans, checkIns: checkIns, endingOn: today)
        XCTAssertEqual(result.map(\.subject), ["专业课", "数学", "英语"])
        XCTAssertEqual(result.map(\.completionRate), [0.0, 0.5, 0.5])
        XCTAssertEqual(result.map(\.plannedUnitCount), [1, 2, 4])
        XCTAssertEqual(result.map(\.checkedInUnitCount), [0, 1, 2])
    }

    // 8. 汇总口径：一天 1/1、另一天 0/2，完成度为 1/3 而非 0.5
    func testRateUsesWindowTotals() throws {
        let plans = InMemoryHabitPlanStore()
        let checkIns = InMemoryCheckInStore()
        let today = try noon(year: 2026, month: 12, day: 3)
        let yesterday = try date(today, dayOffset: -1)

        let todayUnit = try unit(subject: "数学", timeSlot: "早晨")
        let yesterdayUnits = [
            try unit(subject: "数学", timeSlot: "上午"),
            try unit(subject: "数学", timeSlot: "晚上")
        ]
        plans.setPlan([todayUnit], forDay: today)
        plans.setPlan(yesterdayUnits, forDay: yesterday)
        try checkIns.append(makeCheckIn(habitId: todayUnit.id, date: today))

        let stat = try XCTUnwrap(stats(plans: plans, checkIns: checkIns, endingOn: today).first)
        XCTAssertEqual(stat.plannedUnitCount, 3)
        XCTAssertEqual(stat.checkedInUnitCount, 1)
        XCTAssertEqual(stat.completionRate, 1.0 / 3.0, accuracy: 1e-9)
    }
}
