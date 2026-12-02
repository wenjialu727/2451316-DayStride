import XCTest
@testable import DayStrideCore

/// CheckIn 模型契约：字段存取、Codable 往返、按 id 的 Hashable 身份。
final class CheckInTests: XCTestCase {

    private let calendar = Calendar(identifier: .gregorian)

    private func makeCheckIn(
        id: UUID = UUID(),
        habitId: UUID,
        date: Date,
        text: String = "完成了今日任务",
        photoReference: String? = nil,
        category: String? = nil
    ) -> CheckIn {
        CheckIn(
            id: id,
            habitId: habitId,
            date: date,
            text: text,
            photoReference: photoReference,
            category: category
        )
    }

    private func date(year: Int, month: Int, day: Int, hour: Int = 9) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: 0, second: 0))!
    }

    func testCheckInPreservesAllFieldsIncludingOptionals() {
        let id = UUID()
        let habitId = UUID()
        let day = date(year: 2026, month: 12, day: 2)
        let checkIn = makeCheckIn(
            id: id,
            habitId: habitId,
            date: day,
            text: "背了 50 个单词",
            photoReference: "checkin-001.jpg",
            category: "英语"
        )
        XCTAssertEqual(checkIn.id, id)
        XCTAssertEqual(checkIn.habitId, habitId)
        XCTAssertEqual(checkIn.date, day)
        XCTAssertEqual(checkIn.text, "背了 50 个单词")
        XCTAssertEqual(checkIn.photoReference, "checkin-001.jpg")
        XCTAssertEqual(checkIn.category, "英语")
    }

    func testCheckInOptionalDefaultsAreNil() {
        let checkIn = makeCheckIn(habitId: UUID(), date: date(year: 2026, month: 12, day: 2))
        XCTAssertNil(checkIn.photoReference)
        XCTAssertNil(checkIn.category)
    }

    func testCheckInCodableRoundTrip() throws {
        let checkIn = makeCheckIn(
            habitId: UUID(),
            date: date(year: 2026, month: 12, day: 2),
            text: "刷题",
            photoReference: "photo.jpg",
            category: "数学"
        )
        let data = try JSONEncoder().encode(checkIn)
        let decoded = try JSONDecoder().decode(CheckIn.self, from: data)
        XCTAssertEqual(decoded, checkIn)
        XCTAssertEqual(decoded.photoReference, "photo.jpg")
        XCTAssertEqual(decoded.category, "数学")
    }

    func testSameIdInstancesDedupeInSet() {
        let id = UUID()
        let habitId = UUID()
        let day = date(year: 2026, month: 12, day: 2)
        let a = makeCheckIn(id: id, habitId: habitId, date: day, text: "第一次")
        let b = makeCheckIn(id: id, habitId: habitId, date: day, text: "第二次")
        let set = Set([a, b])
        XCTAssertEqual(set.count, 1)
    }
}
