import XCTest
@testable import DayStrideCore

/// DefaultPlanFactory：数量、顺序、强度、短数组截断、空输入、可复现性。
final class DefaultPlanFactoryTests: XCTestCase {

    private func makeDefaultUnits() throws -> [HabitUnit] {
        try DefaultPlanFactory.units(
            subjects: DefaultPlanFactory.defaultSubjects,
            slots: DefaultPlanFactory.defaultSlots
        )
    }

    // 1. 默认输入生成 3 个单元
    func testDefaultInputProducesThreeUnits() throws {
        XCTAssertEqual(try makeDefaultUnits().count, 3)
    }

    // 2. 单元顺序：科目与时段都按默认数组的位置配对
    func testUnitsFollowSubjectAndSlotOrder() throws {
        let units = try makeDefaultUnits()
        XCTAssertEqual(units.map(\.subject), ["数学", "英语", "专业课"])
        XCTAssertEqual(units.map(\.timeSlot), ["早晨", "上午", "晚上"])
    }

    // 3. 强度依次 2/2/1
    func testIntensitiesFollowFixedSchedule() throws {
        XCTAssertEqual(try makeDefaultUnits().map(\.intensity), [2, 2, 1])
    }

    // 4. 科目 2 个、时段 3 个时只生成 2 个单元
    func testShorterArrayBoundsUnitCount() throws {
        let units = try DefaultPlanFactory.units(
            subjects: ["数学", "英语"],
            slots: DefaultPlanFactory.defaultSlots
        )
        XCTAssertEqual(units.count, 2)
        XCTAssertEqual(units.map(\.subject), ["数学", "英语"])
        XCTAssertEqual(units.map(\.timeSlot), ["早晨", "上午"])
    }

    // 5. 空科目数组抛 emptySubject
    func testEmptySubjectsThrows() {
        XCTAssertThrowsError(
            try DefaultPlanFactory.units(subjects: [], slots: DefaultPlanFactory.defaultSlots)
        ) { error in
            XCTAssertEqual(error as? ValidationError, .emptySubject)
        }
    }

    // 6. 空时段数组抛 emptyTimeSlot
    func testEmptySlotsThrows() {
        XCTAssertThrowsError(
            try DefaultPlanFactory.units(subjects: DefaultPlanFactory.defaultSubjects, slots: [])
        ) { error in
            XCTAssertEqual(error as? ValidationError, .emptyTimeSlot)
        }
    }

    // 7. 两次调用除 id 外字段完全一致
    func testGenerationIsRepeatableExceptIdentifiers() throws {
        let first = try makeDefaultUnits()
        let second = try makeDefaultUnits()

        XCTAssertEqual(first.count, second.count)
        for (lhs, rhs) in zip(first, second) {
            XCTAssertEqual(lhs.subject, rhs.subject)
            XCTAssertEqual(lhs.timeSlot, rhs.timeSlot)
            XCTAssertEqual(lhs.intensity, rhs.intensity)
        }
    }
}
