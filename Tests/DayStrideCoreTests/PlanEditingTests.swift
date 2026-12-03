import XCTest
@testable import DayStrideCore

/// PlanEditing：科目与时段清洗、强度夹取、按 id 增删。
final class PlanEditingTests: XCTestCase {

    // 1. 科目去空白，全空白返回 nil
    func testSanitizedSubjectTrimsAndRejectsBlank() {
        XCTAssertEqual(PlanEditing.sanitizedSubject("  编译原理  "), "编译原理")
        XCTAssertNil(PlanEditing.sanitizedSubject("   "))
    }

    // 2. 超长科目截断到 12 字
    func testLongSubjectIsTruncated() throws {
        let raw = "一二三四五六七八九十一二三四五"
        let sanitized = try XCTUnwrap(PlanEditing.sanitizedSubject(raw))
        XCTAssertEqual(sanitized.count, 12)
        XCTAssertEqual(sanitized, String(raw.prefix(12)))
    }

    // 3. 时段空输入回落占位文案，其余去空白
    func testSanitizedTimeSlotFallsBackAndTrims() {
        XCTAssertEqual(PlanEditing.sanitizedTimeSlot(""), "今天")
        XCTAssertEqual(PlanEditing.sanitizedTimeSlot("  上午  "), "上午")
    }

    // 4. 强度越界夹取到 10...180
    func testIntensityIsClamped() {
        XCTAssertEqual(PlanEditing.clampedIntensity(-5), 10)
        XCTAssertEqual(PlanEditing.clampedIntensity(500), 180)
        XCTAssertEqual(PlanEditing.clampedIntensity(45), 45)
    }

    // 5. 追加新单元；同 id 覆盖原位且不重复
    func testUpsertAppendsThenReplacesSameId() {
        let id = UUID()
        let original = HabitUnit(id: id, subject: "数学", timeSlot: "早晨", intensity: 30)

        let appended = PlanEditing.upserting(original, into: [])
        XCTAssertEqual(appended.count, 1)

        let replacement = HabitUnit(id: id, subject: "数学", timeSlot: "早晨", intensity: 90)
        let merged = PlanEditing.upserting(replacement, into: appended)
        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged.first?.intensity, 90)
    }

    // 6. 按 id 移除；不存在的 id 不影响原数组
    func testRemovingById() throws {
        let first = HabitUnit(subject: "数学", timeSlot: "早晨", intensity: 30)
        let second = HabitUnit(subject: "英语", timeSlot: "晚上", intensity: 20)

        let removed = PlanEditing.removing(id: first.id, from: [first, second])
        XCTAssertEqual(removed.count, 1)
        let remaining = try XCTUnwrap(removed.first)
        XCTAssertEqual(remaining.id, second.id)

        let unchanged = PlanEditing.removing(id: UUID(), from: [first, second])
        XCTAssertEqual(unchanged.count, 2)
    }
}
