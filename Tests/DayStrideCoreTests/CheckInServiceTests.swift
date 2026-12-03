import XCTest
@testable import DayStrideCore

/// CheckInService 主流程：写入、幂等、照片、概览与计数。
final class CheckInServiceTests: XCTestCase {

    private var directory: URL!
    private var photos: FilePhotoStore!
    private var checkIns: InMemoryCheckInStore!
    private var plans: InMemoryHabitPlanStore!
    private var service: CheckInService!

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }()

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-flow-\(UUID().uuidString)", isDirectory: true)
        photos = try FilePhotoStore(directory: directory)
        checkIns = InMemoryCheckInStore()
        plans = InMemoryHabitPlanStore()
        service = CheckInService(checkIns: checkIns, plans: plans, photos: photos, calendar: calendar)
    }

    override func tearDownWithError() throws {
        if let directory = directory {
            try? FileManager.default.removeItem(at: directory)
        }
        photos = nil
        checkIns = nil
        plans = nil
        service = nil
        directory = nil
        try super.tearDownWithError()
    }

    private func date(day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: 0, second: 0))!
    }

    private func draft(
        habitId: UUID,
        day: Int,
        text: String = "打卡",
        photo: Data? = nil
    ) -> CheckInDraft {
        CheckInDraft(habitId: habitId, date: date(day: day), text: text, photoData: photo, category: nil)
    }

    private func unit(subject: String) -> HabitUnit {
        HabitUnit(subject: subject, timeSlot: "08:00-10:00", intensity: 2)
    }

    private func jpgFileCount() throws -> Int {
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return names.filter { $0.lowercased().hasSuffix(".jpg") }.count
    }

    // 1. 无照片打卡
    func testRecordWithoutPhoto() throws {
        let result = try service.record(draft(habitId: UUID(), day: 3))
        XCTAssertTrue(result.wasCreated)
        XCTAssertNil(result.photoFilename)
        XCTAssertNil(result.checkIn.photoReference)
        XCTAssertEqual(checkIns.allCheckIns().count, 1)
    }

    // 2. 带照片打卡
    func testRecordWithPhoto() throws {
        let habitId = UUID()
        let photoData = Data("flow-photo-bytes".utf8)
        let result = try service.record(draft(habitId: habitId, day: 3, photo: photoData))
        let filename = try XCTUnwrap(result.photoFilename)
        XCTAssertEqual(try photos.load(filename: filename), photoData)
        XCTAssertEqual(result.checkIn.photoReference, filename)
    }

    // 3. 同一天同 habitId 再打卡幂等
    func testSameDaySameHabitIsIdempotent() throws {
        let habitId = UUID()
        let first = try service.record(draft(habitId: habitId, day: 3, text: "第一次", photo: Data("first".utf8)))
        let photoCountBefore = try jpgFileCount()

        let second = try service.record(draft(habitId: habitId, day: 3, text: "第二次", photo: Data("second".utf8)))

        XCTAssertFalse(second.wasCreated)
        XCTAssertEqual(second.checkIn.id, first.checkIn.id)
        XCTAssertEqual(second.photoFilename, first.photoFilename)
        XCTAssertEqual(checkIns.allCheckIns().count, 1)
        XCTAssertEqual(try jpgFileCount(), photoCountBefore)
    }

    // 4. 同一天不同 habitId 打卡
    func testSameDayDifferentHabitsBothCreated() throws {
        let first = try service.record(draft(habitId: UUID(), day: 3))
        let second = try service.record(draft(habitId: UUID(), day: 3))
        XCTAssertTrue(first.wasCreated)
        XCTAssertTrue(second.wasCreated)
        XCTAssertEqual(checkIns.allCheckIns().count, 2)
    }

    // 5. 不同天同 habitId 打卡，各自照片独立
    func testDifferentDaysSameHabitSeparatePhotos() throws {
        let habitId = UUID()
        let first = try service.record(draft(habitId: habitId, day: 3, photo: Data("day-three".utf8)))
        let second = try service.record(draft(habitId: habitId, day: 4, photo: Data("day-four".utf8)))

        XCTAssertEqual(checkIns.allCheckIns().count, 2)
        let firstFile = try XCTUnwrap(first.photoFilename)
        let secondFile = try XCTUnwrap(second.photoFilename)
        XCTAssertNotEqual(firstFile, secondFile)
        XCTAssertEqual(try photos.load(filename: firstFile), Data("day-three".utf8))
        XCTAssertEqual(try photos.load(filename: secondFile), Data("day-four".utf8))
    }

    // 11. overview 无计划返回空数组
    func testOverviewWithoutPlanIsEmpty() {
        XCTAssertTrue(service.overview(on: date(day: 3)).isEmpty)
    }

    // 12. overview 有计划未打卡
    func testOverviewWithPlanAndNoCheckIns() {
        let a = unit(subject: "数学")
        let b = unit(subject: "英语")
        plans.setPlan([a, b], forDay: date(day: 3))

        let items = service.overview(on: date(day: 3))
        XCTAssertEqual(items.count, 2)
        XCTAssertEqual(items.map { $0.unit.id }, [a.id, b.id])
        XCTAssertTrue(items.allSatisfy { !$0.isCheckedIn })
        XCTAssertTrue(items.allSatisfy { $0.photoFilename == nil })
    }

    // 13. overview 部分打卡，顺序与计划一致
    func testOverviewPartialCheckInKeepsPlanOrder() throws {
        let a = unit(subject: "数学")
        let b = unit(subject: "英语")
        let c = unit(subject: "政治")
        plans.setPlan([a, b, c], forDay: date(day: 3))

        _ = try service.record(draft(habitId: c.id, day: 3, photo: Data("politics".utf8)))
        _ = try service.record(draft(habitId: a.id, day: 3))

        let items = service.overview(on: date(day: 3))
        XCTAssertEqual(items.map { $0.unit.id }, [a.id, b.id, c.id])
        XCTAssertTrue(items[0].isCheckedIn)
        XCTAssertFalse(items[1].isCheckedIn)
        XCTAssertTrue(items[2].isCheckedIn)
        XCTAssertNotNil(items[2].photoFilename)
        XCTAssertNil(items[0].photoFilename)
    }

    // 14. recordCount：计划 3 单元、打卡 2 个
    func testRecordCountReportsPlannedAndChecked() throws {
        let a = unit(subject: "数学")
        let b = unit(subject: "英语")
        let c = unit(subject: "政治")
        plans.setPlan([a, b, c], forDay: date(day: 3))
        _ = try service.record(draft(habitId: a.id, day: 3))
        _ = try service.record(draft(habitId: b.id, day: 3))

        let count = service.recordCount(on: date(day: 3))
        XCTAssertEqual(count.total, 3)
        XCTAssertEqual(count.checkedIn, 2)
    }
}
