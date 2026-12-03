import XCTest
@testable import DayStrideCore

/// 计划存储加固：日历归一、跨日隔离、新旧落盘格式、同日覆盖与去重。
final class HabitPlanStoreHardeningTests: XCTestCase {
    private var directory: URL!
    private var fileURL: URL!

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai") ?? .current
        return calendar
    }()

    override func setUpWithError() throws {
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("HabitPlanStoreHardening-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        fileURL = directory.appendingPathComponent("plans.json")
    }

    override func tearDownWithError() throws {
        if let directory {
            try? FileManager.default.removeItem(at: directory)
        }
    }

    private func makeDate(day: Int, hour: Int, minute: Int = 0) throws -> Date {
        var components = DateComponents()
        components.year = 2026
        components.month = 12
        components.day = day
        components.hour = hour
        components.minute = minute
        return try XCTUnwrap(calendar.date(from: components))
    }

    private func unit(subject: String = "数学", timeSlot: String = "早晨") throws -> HabitUnit {
        try PlanValidator.validate(subject: subject, timeSlot: timeSlot, intensity: 2)
    }

    // 1. 同日 23:30 写入、00:10 查询命中（键按同一日历归一）
    func testLateNightWriteIsFoundEarlierSameDay() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        let written = try makeDate(day: 3, hour: 23, minute: 30)
        let queried = try makeDate(day: 3, hour: 0, minute: 10)

        store.setPlan([try unit()], forDay: written, calendar: calendar)

        let plan = try XCTUnwrap(store.plan(forDay: queried, calendar: calendar))
        XCTAssertEqual(plan.count, 1)
    }

    // 2. 跨日查询返回 nil
    func testNextDayReturnsNil() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        store.setPlan([try unit()], forDay: try makeDate(day: 3, hour: 23, minute: 30), calendar: calendar)

        XCTAssertNil(store.plan(forDay: try makeDate(day: 4, hour: 0, minute: 10), calendar: calendar))
    }

    // 3. 非零点写入、更早时刻查询命中
    func testNoonWriteIsFoundInMorning() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        store.setPlan([try unit()], forDay: try makeDate(day: 3, hour: 12), calendar: calendar)

        let plan = try XCTUnwrap(store.plan(forDay: try makeDate(day: 3, hour: 8), calendar: calendar))
        XCTAssertEqual(plan.count, 1)
    }

    // 4. 落盘 JSON 顶层是对象数组，每项含 date 与 units
    func testPersistedJSONUsesEntryObjects() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        store.setPlan([try unit()], forDay: try makeDate(day: 3, hour: 12), calendar: calendar)

        let data = try Data(contentsOf: fileURL)
        let json = try JSONSerialization.jsonObject(with: data)
        let array = try XCTUnwrap(json as? [[String: Any]])
        XCTAssertEqual(array.count, 1)
        for item in array {
            XCTAssertNotNil(item["date"])
            XCTAssertNotNil(item["units"])
        }
    }

    // 5. 旧字典格式文件能被初始化并查到
    func testLegacyDictionaryFileIsReadable() throws {
        let day = try makeDate(day: 3, hour: 12)
        let legacy = [calendar.startOfDay(for: day): [try unit()]]
        try JSONEncoder().encode(legacy).write(to: fileURL)

        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        let plan = try XCTUnwrap(store.plan(forDay: day, calendar: calendar))
        XCTAssertEqual(plan.count, 1)
    }

    // 6. 同日两次 setPlan 只保留最后一次
    func testSameDayOverwriteKeepsLatestPlan() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        let day = try makeDate(day: 3, hour: 12)

        store.setPlan([try unit(timeSlot: "早晨")], forDay: day, calendar: calendar)
        store.setPlan([try unit(timeSlot: "晚上")], forDay: day, calendar: calendar)

        let plan = try XCTUnwrap(store.plan(forDay: day, calendar: calendar))
        XCTAssertEqual(plan.count, 1)
        XCTAssertEqual(plan.first?.timeSlot, "晚上")
    }

    // 7. 同 id 单元去重，保留最后一份
    func testDuplicatedUnitIdsKeepLastOccurrence() throws {
        let store = try JSONFileHabitPlanStore(fileURL: fileURL)
        let day = try makeDate(day: 3, hour: 12)
        let sharedId = UUID()

        let first = HabitUnit(id: sharedId, subject: "数学", timeSlot: "早晨", intensity: 1)
        let other = try unit(subject: "英语", timeSlot: "上午")
        let last = HabitUnit(id: sharedId, subject: "数学", timeSlot: "早晨", intensity: 3)

        store.setPlan([first, other, last], forDay: day, calendar: calendar)

        let plan = try XCTUnwrap(store.plan(forDay: day, calendar: calendar))
        XCTAssertEqual(plan.count, 2)
        let matched = try XCTUnwrap(plan.first { $0.id == sharedId })
        XCTAssertEqual(matched.intensity, 3)
    }

    // 8. 写入后新建第二个实例读同一文件结果一致
    func testSecondInstanceReadsSameFile() throws {
        let day = try makeDate(day: 3, hour: 12)
        let first = try JSONFileHabitPlanStore(fileURL: fileURL)
        first.setPlan([try unit()], forDay: day, calendar: calendar)

        let second = try JSONFileHabitPlanStore(fileURL: fileURL)
        let plan = try XCTUnwrap(second.plan(forDay: day, calendar: calendar))
        XCTAssertEqual(plan.map(\.subject), ["数学"])
    }
}
