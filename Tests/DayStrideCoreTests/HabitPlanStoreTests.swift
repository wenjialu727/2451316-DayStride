import XCTest
@testable import DayStrideCore

/// HabitPlanStore 契约：按日设置 / 查询、同日覆盖、按 id 去重。
final class HabitPlanStoreTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func date(year: Int, month: Int, day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 8, minute: 0, second: 0))!
    }

    private func unit(id: UUID = UUID(), subject: String) -> HabitUnit {
        HabitUnit(id: id, subject: subject, timeSlot: "08:00-10:00", intensity: 2)
    }

    // 7. 计划按日设置后可查询
    func testSetThenQueryPlan() {
        let store = InMemoryHabitPlanStore()
        let day = date(year: 2026, month: 12, day: 3)
        let math = unit(subject: "数学")
        let english = unit(subject: "英语")
        let plan = [math, english]
        store.setPlan(plan, forDay: day)
        XCTAssertEqual(store.plan(forDay: day, calendar: calendar), plan)
    }

    // 8. 同日重复设置计划返回最新一份
    func testResetReturnsLatestPlan() {
        let store = InMemoryHabitPlanStore()
        let day = date(year: 2026, month: 12, day: 3)
        let first = [unit(subject: "数学")]
        let second = [unit(subject: "政治"), unit(subject: "英语")]
        store.setPlan(first, forDay: day)
        store.setPlan(second, forDay: day)
        XCTAssertEqual(store.plan(forDay: day, calendar: calendar), second)
    }

    func testJSONPlanRoundTrip() throws {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-plan-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        let url = dir.appendingPathComponent("plan.json")
        let store = try JSONFileHabitPlanStore(fileURL: url)
        let day = date(year: 2026, month: 12, day: 3)
        let plan = [unit(subject: "数学"), unit(subject: "英语")]
        store.setPlan(plan, forDay: day)
        let reloaded = try JSONFileHabitPlanStore(fileURL: url)
        XCTAssertEqual(reloaded.plan(forDay: day, calendar: calendar), plan)
    }
}
