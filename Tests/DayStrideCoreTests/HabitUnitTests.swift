import XCTest
@testable import DayStrideCore

/// HabitUnit 模型契约：字段存取、Codable 往返、按 id 的 Hashable 身份。
final class HabitUnitTests: XCTestCase {

    private func makeUnit(
        id: UUID = UUID(),
        subject: String = "数学",
        timeSlot: String = "08:00-10:00",
        intensity: Int = 2
    ) -> HabitUnit {
        HabitUnit(id: id, subject: subject, timeSlot: timeSlot, intensity: intensity)
    }

    func testHabitUnitPreservesAllFields() {
        let id = UUID()
        let unit = makeUnit(id: id, subject: "英语", timeSlot: "14:00-16:00", intensity: 3)
        XCTAssertEqual(unit.id, id)
        XCTAssertEqual(unit.subject, "英语")
        XCTAssertEqual(unit.timeSlot, "14:00-16:00")
        XCTAssertEqual(unit.intensity, 3)
    }

    func testHabitUnitCodableRoundTrip() throws {
        let unit = makeUnit()
        let data = try JSONEncoder().encode(unit)
        let decoded = try JSONDecoder().decode(HabitUnit.self, from: data)
        XCTAssertEqual(decoded, unit)
        XCTAssertEqual(decoded.subject, unit.subject)
        XCTAssertEqual(decoded.timeSlot, unit.timeSlot)
        XCTAssertEqual(decoded.intensity, unit.intensity)
    }

    func testSameIdInstancesDedupeInSet() {
        let id = UUID()
        let a = makeUnit(id: id, subject: "数学", intensity: 1)
        let b = makeUnit(id: id, subject: "政治", intensity: 3)
        let set = Set([a, b])
        XCTAssertEqual(set.count, 1)
    }
}
