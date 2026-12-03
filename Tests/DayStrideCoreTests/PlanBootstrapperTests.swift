import XCTest
@testable import DayStrideCore

/// 记录写入日期的计划存储桩：用于精确断言播种边界。
private final class RecordingPlanStore: HabitPlanStore, @unchecked Sendable {
    private var storage: [Date: [HabitUnit]] = [:]
    private(set) var writtenDays: [Date] = []

    func setPlan(_ units: [HabitUnit], forDay day: Date) {
        storage[day] = units
        writtenDays.append(day)
    }

    func plan(forDay day: Date, calendar: Calendar) -> [HabitUnit]? {
        for (key, value) in storage where calendar.isDate(key, inSameDayAs: day) {
            return value
        }
        return nil
    }
}

/// PlanBootstrapper：七天覆盖、日程边界、只补空缺、幂等、覆盖重写。
final class PlanBootstrapperTests: XCTestCase {

    private let calendar = Calendar.current

    private func makeStart() throws -> Date {
        let components = DateComponents(year: 2026, month: 12, day: 3, hour: 15, minute: 30)
        return try XCTUnwrap(calendar.date(from: components))
    }

    // 8. 空计划存储播种返回 7，且 7 天每天 3 个单元
    func testEmptyStoreReceivesSevenDays() throws {
        let store = InMemoryHabitPlanStore()
        let bootstrapper = PlanBootstrapper(plans: store, calendar: calendar)
        let start = try makeStart()

        XCTAssertEqual(bootstrapper.bootstrap(from: start), 7)

        let firstDay = calendar.startOfDay(for: start)
        for offset in 0..<PlanBootstrapper.defaultDayCount {
            let day = try XCTUnwrap(calendar.date(byAdding: .day, value: offset, to: firstDay))
            let plan = try XCTUnwrap(store.plan(forDay: day, calendar: calendar))
            XCTAssertEqual(plan.count, 3)
        }
    }

    // 9. 连续日期：第一天为 startOfDay(for: start)，相邻两天相差 1 天
    func testDaysAreConsecutiveStartingAtStartOfDay() throws {
        let store = RecordingPlanStore()
        let bootstrapper = PlanBootstrapper(plans: store, calendar: calendar)
        let start = try makeStart()

        XCTAssertEqual(bootstrapper.bootstrap(from: start), 7)

        let firstDay = calendar.startOfDay(for: start)
        XCTAssertEqual(store.writtenDays.count, 7)
        XCTAssertEqual(store.writtenDays.first, firstDay)

        for index in 0..<(store.writtenDays.count - 1) {
            let delta = calendar.dateComponents(
                [.day],
                from: store.writtenDays[index],
                to: store.writtenDays[index + 1]
            ).day
            XCTAssertEqual(delta, 1)
        }
    }

    // 10. 已有 1 天计划时（overwrite false）返回 6，且该天单元 id 不变
    func testExistingDayIsPreserved() throws {
        let store = InMemoryHabitPlanStore()
        let start = try makeStart()
        let firstDay = calendar.startOfDay(for: start)
        let existing = try PlanValidator.validate(subject: "政治", timeSlot: "下午", intensity: 3)
        store.setPlan([existing], forDay: firstDay)

        let bootstrapper = PlanBootstrapper(plans: store, calendar: calendar)
        XCTAssertEqual(bootstrapper.bootstrap(from: start), 6)

        let plan = try XCTUnwrap(store.plan(forDay: firstDay, calendar: calendar))
        XCTAssertEqual(plan.map(\.id), [existing.id])
    }

    // 11. 同一存储连续播种两次，第二次返回 0
    func testSecondRunWithoutOverwriteWritesNothing() throws {
        let store = InMemoryHabitPlanStore()
        let bootstrapper = PlanBootstrapper(plans: store, calendar: calendar)
        let start = try makeStart()

        XCTAssertEqual(bootstrapper.bootstrap(from: start), 7)
        XCTAssertEqual(bootstrapper.bootstrap(from: start), 0)
    }

    // 12. overwrite true 返回 7，已有天的单元 id 全部换新
    func testOverwriteReplacesExistingPlans() throws {
        let store = InMemoryHabitPlanStore()
        let bootstrapper = PlanBootstrapper(plans: store, calendar: calendar)
        let start = try makeStart()
        let firstDay = calendar.startOfDay(for: start)

        XCTAssertEqual(bootstrapper.bootstrap(from: start), 7)
        let previousIds = try XCTUnwrap(store.plan(forDay: firstDay, calendar: calendar)).map(\.id)

        XCTAssertEqual(bootstrapper.bootstrap(from: start, overwrite: true), 7)
        let currentIds = try XCTUnwrap(store.plan(forDay: firstDay, calendar: calendar)).map(\.id)

        XCTAssertEqual(currentIds.count, previousIds.count)
        XCTAssertTrue(Set(previousIds).isDisjoint(with: Set(currentIds)))
    }
}
