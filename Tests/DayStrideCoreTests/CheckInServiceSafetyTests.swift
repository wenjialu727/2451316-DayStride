import XCTest
@testable import DayStrideCore

/// 追加总是抛错的存储桩，用于验证照片回滚。
final class ThrowingCheckInStore: CheckInStore, @unchecked Sendable {
    func append(_ checkIn: CheckIn) throws {
        throw StoreError.duplicateId
    }

    func checkIns(onDay day: Date, calendar: Calendar) -> [CheckIn] {
        []
    }

    func allCheckIns() -> [CheckIn] {
        []
    }
}

/// 支持删除的可变存储桩，用于验证 undo。
final class MutableTestCheckInStore: MutableCheckInStore, @unchecked Sendable {
    private var storage: [CheckIn] = []

    func append(_ checkIn: CheckIn) throws {
        guard !storage.contains(where: { $0.id == checkIn.id }) else {
            throw StoreError.duplicateId
        }
        storage.append(checkIn)
    }

    func checkIns(onDay day: Date, calendar: Calendar) -> [CheckIn] {
        storage.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    func allCheckIns() -> [CheckIn] {
        storage
    }

    func remove(id: UUID) throws {
        storage.removeAll { $0.id == id }
    }
}

/// 回滚与撤回：失败不留孤儿照片、undo 删照片与记录。
final class CheckInServiceSafetyTests: XCTestCase {

    private var directory: URL!
    private var photos: FilePhotoStore!
    private var plans: InMemoryHabitPlanStore!

    private let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar
    }()

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-flow-safety-\(UUID().uuidString)", isDirectory: true)
        photos = try FilePhotoStore(directory: directory)
        plans = InMemoryHabitPlanStore()
    }

    override func tearDownWithError() throws {
        if let directory = directory {
            try? FileManager.default.removeItem(at: directory)
        }
        photos = nil
        plans = nil
        directory = nil
        try super.tearDownWithError()
    }

    private func date(day: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: 9, minute: 0, second: 0))!
    }

    private func draft(habitId: UUID, day: Int, photo: Data? = nil) -> CheckInDraft {
        CheckInDraft(habitId: habitId, date: date(day: day), text: "打卡", photoData: photo, category: nil)
    }

    private func jpgFileCount() throws -> Int {
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return names.filter { $0.lowercased().hasSuffix(".jpg") }.count
    }

    // 6. 注入抛错存储 + 带照片：抛错且回滚照片
    func testFailingAppendRollsBackPhoto() throws {
        let store = ThrowingCheckInStore()
        let service = CheckInService(checkIns: store, plans: plans, photos: photos, calendar: calendar)

        XCTAssertThrowsError(try service.record(draft(habitId: UUID(), day: 3, photo: Data("rollback".utf8)))) { error in
            XCTAssertEqual(error as? StoreError, .duplicateId)
        }
        XCTAssertEqual(try jpgFileCount(), 0)
    }

    // 7. 注入抛错存储 + 无照片：抛错且无新增记录
    func testFailingAppendWithoutPhotoLeavesNoRecord() throws {
        let store = ThrowingCheckInStore()
        let service = CheckInService(checkIns: store, plans: plans, photos: photos, calendar: calendar)

        XCTAssertThrowsError(try service.record(draft(habitId: UUID(), day: 3))) { error in
            XCTAssertEqual(error as? StoreError, .duplicateId)
        }
        XCTAssertTrue(store.allCheckIns().isEmpty)
        XCTAssertEqual(try jpgFileCount(), 0)
    }

    // 8. undo 已有打卡：返回 true，记录与照片都被删
    func testUndoRemovesRecordAndPhoto() throws {
        let store = MutableTestCheckInStore()
        let service = CheckInService(checkIns: store, plans: plans, photos: photos, calendar: calendar)
        let habitId = UUID()
        let result = try service.record(draft(habitId: habitId, day: 3, photo: Data("undo-photo".utf8)))
        let filename = try XCTUnwrap(result.photoFilename)

        XCTAssertTrue(try service.undo(habitId: habitId, on: date(day: 3), in: store))
        XCTAssertTrue(store.allCheckIns().isEmpty)
        XCTAssertFalse(FileManager.default.fileExists(atPath: directory.appendingPathComponent(filename).path))
    }

    // 9. undo 无打卡：返回 false，不抛错
    func testUndoWithoutCheckInReturnsFalse() throws {
        let store = MutableTestCheckInStore()
        let service = CheckInService(checkIns: store, plans: plans, photos: photos, calendar: calendar)
        XCTAssertFalse(try service.undo(habitId: UUID(), on: date(day: 3), in: store))
    }

    // 10. undo 时照片已被外部删除：仍返回 true，不抛 notFound
    func testUndoToleratesExternallyDeletedPhoto() throws {
        let store = MutableTestCheckInStore()
        let service = CheckInService(checkIns: store, plans: plans, photos: photos, calendar: calendar)
        let habitId = UUID()
        let result = try service.record(draft(habitId: habitId, day: 3, photo: Data("external-delete".utf8)))
        let filename = try XCTUnwrap(result.photoFilename)
        try photos.delete(filename: filename)

        XCTAssertTrue(try service.undo(habitId: habitId, on: date(day: 3), in: store))
        XCTAssertTrue(store.allCheckIns().isEmpty)
    }
}
