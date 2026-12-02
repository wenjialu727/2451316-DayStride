import XCTest
@testable import DayStrideCore

/// 计划校验：subject / timeSlot 非空、intensity 1–3，非法抛明确错误类型。
final class PlanValidatorTests: XCTestCase {

    private func expectThrow(
        subject: String = "数学",
        timeSlot: String = "08:00-10:00",
        intensity: Int = 2,
        expected: ValidationError,
        file: StaticString = #file,
        line: UInt = #line
    ) {
        XCTAssertThrowsError(
            try PlanValidator.validate(subject: subject, timeSlot: timeSlot, intensity: intensity),
            file: file,
            line: line
        ) { error in
            XCTAssertEqual(error as? ValidationError, expected, file: file, line: line)
        }
    }

    // 8. 空 subject 抛 emptySubject
    func testEmptySubjectThrowsEmptySubject() {
        expectThrow(subject: "", expected: .emptySubject)
    }

    // 9. 全空格 subject 抛 emptySubject
    func testWhitespaceOnlySubjectThrowsEmptySubject() {
        expectThrow(subject: "   \n\t ", expected: .emptySubject)
    }

    // 10. 空 timeSlot 抛 emptyTimeSlot
    func testEmptyTimeSlotThrowsEmptyTimeSlot() {
        expectThrow(timeSlot: "", expected: .emptyTimeSlot)
    }

    // 11. intensity 0 抛 invalidIntensity
    func testIntensityZeroThrowsInvalidIntensity() {
        expectThrow(intensity: 0, expected: .invalidIntensity)
    }

    // 12. intensity 4 抛 invalidIntensity
    func testIntensityFourThrowsInvalidIntensity() {
        expectThrow(intensity: 4, expected: .invalidIntensity)
    }

    func testValidInputReturnsHabitUnit() throws {
        let unit = try PlanValidator.validate(subject: " 数学 ", timeSlot: "08:00-10:00", intensity: 1)
        XCTAssertEqual(unit.subject, " 数学 ")
        XCTAssertEqual(unit.timeSlot, "08:00-10:00")
        XCTAssertEqual(unit.intensity, 1)
    }
}
