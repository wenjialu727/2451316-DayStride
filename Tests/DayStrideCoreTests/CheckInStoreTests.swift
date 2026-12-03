import XCTest
@testable import DayStrideCore

/// CheckInStore 契约：按 id 判重、按日历日查询、存储层不做业务去重；JSON 落盘与并发安全。
final class CheckInStoreTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func date(year: Int, month: Int, day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 0, second: 0))!
    }

    private func tempFileURL(named name: String) -> URL {
        let dir = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-checkin-tests-\(UUID().uuidString)", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent(name)
    }

    private func makeCheckIn(id: UUID = UUID(), habitId: UUID, date: Date, text: String = "打卡") -> CheckIn {
        CheckIn(id: id, habitId: habitId, date: date, text: text, photoReference: nil, category: nil)
    }

    // 1. append 后按日查询返回该条
    func testAppendThenSameDayQueryReturnsIt() {
        let store = InMemoryCheckInStore()
        let day = date(year: 2026, month: 12, day: 3)
        let checkIn = makeCheckIn(habitId: UUID(), date: day)
        XCTAssertNoThrow(try store.append(checkIn))
        XCTAssertEqual(store.checkIns(onDay: day, calendar: calendar), [checkIn])
    }

    // 2. append 相同 id 两次抛 duplicateId
    func testDuplicateIdThrows() {
        let store = InMemoryCheckInStore()
        let day = date(year: 2026, month: 12, day: 3)
        let id = UUID()
        let first = makeCheckIn(id: id, habitId: UUID(), date: day)
        let second = makeCheckIn(id: id, habitId: UUID(), date: day, text: "重复")
        XCTAssertNoThrow(try store.append(first))
        XCTAssertThrowsError(try store.append(second)) { error in
            XCTAssertEqual(error as? StoreError, .duplicateId)
        }
        XCTAssertEqual(store.allCheckIns().count, 1)
    }

    // 3. 不同日历日的打卡按日查询不混杂
    func testDifferentDaysDoNotMix() {
        let store = InMemoryCheckInStore()
        let day1 = date(year: 2026, month: 12, day: 3)
        let day2 = date(year: 2026, month: 12, day: 4)
        let c1 = makeCheckIn(habitId: UUID(), date: day1)
        let c2 = makeCheckIn(habitId: UUID(), date: day2)
        XCTAssertNoThrow(try store.append(c1))
        XCTAssertNoThrow(try store.append(c2))
        XCTAssertEqual(store.checkIns(onDay: day1, calendar: calendar), [c1])
        XCTAssertEqual(store.checkIns(onDay: day2, calendar: calendar), [c2])
    }

    // 4. 空 store 按日查询为空
    func testEmptyStoreSameDayQueryIsEmpty() {
        let store = InMemoryCheckInStore()
        let day = date(year: 2026, month: 12, day: 3)
        XCTAssertEqual(store.checkIns(onDay: day, calendar: calendar), [])
    }

    // 16. 同 habitId 同日两条不同 id 的打卡 append 均成功（存储层不去重）
    func testSameHabitSameDayDifferentIdsBothStored() {
        let store = InMemoryCheckInStore()
        let habitId = UUID()
        let day = date(year: 2026, month: 12, day: 3)
        let a = makeCheckIn(id: UUID(), habitId: habitId, date: day, text: "a")
        let b = makeCheckIn(id: UUID(), habitId: habitId, date: day, text: "b")
        XCTAssertNoThrow(try store.append(a))
        XCTAssertNoThrow(try store.append(b))
        XCTAssertEqual(store.checkIns(onDay: day, calendar: calendar).count, 2)
    }

    // 5. JSONFileCheckInStore 落盘后新实例加载 round-trip 相等
    func testJSONRoundTrip() throws {
        let url = tempFileURL(named: "checkins.json")
        let store = try JSONFileCheckInStore(fileURL: url)
        let day = date(year: 2026, month: 12, day: 3)
        let c1 = makeCheckIn(habitId: UUID(), date: day, text: "round-trip")
        try store.append(c1)
        let reloaded = try JSONFileCheckInStore(fileURL: url)
        XCTAssertEqual(reloaded.allCheckIns(), [c1])
    }

    // 6. 损坏 JSON 文件加载抛 corruptFile
    func testCorruptJSONThrowsCorruptFile() throws {
        let url = tempFileURL(named: "corrupt.json")
        try "not valid json {{{".write(to: url, atomically: true, encoding: .utf8)
        XCTAssertThrowsError(try JSONFileCheckInStore(fileURL: url)) { error in
            XCTAssertEqual(error as? StoreError, .corruptFile)
        }
    }

    // 15. 并发 append 1000 条后 allCheckIns 数量等于 1000
    func testConcurrentAppendCount() {
        let store = InMemoryCheckInStore()
        let day = date(year: 2026, month: 12, day: 3)
        DispatchQueue.concurrentPerform(iterations: 1000) { i in
            let checkIn = CheckIn(id: UUID(), habitId: UUID(), date: day, text: "c\(i)", photoReference: nil, category: nil)
            do {
                try store.append(checkIn)
            } catch {
                XCTFail("unexpected error: \(error)")
            }
        }
        XCTAssertEqual(store.allCheckIns().count, 1000)
    }
}
