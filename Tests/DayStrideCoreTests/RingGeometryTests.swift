import XCTest
@testable import DayStrideCore

/// RingGeometry：扇区划分、填充标记、间隙单调性与整体完成度。
final class RingGeometryTests: XCTestCase {

    // 1. 无计划时返回空数组
    func testZeroPlannedProducesNoSegments() {
        XCTAssertTrue(RingGeometry.segments(planned: 0, completed: 0).isEmpty)
    }

    // 2. 单个已填扇区从 0 开始
    func testSingleCompletedSegmentStartsAtZero() throws {
        let segments = RingGeometry.segments(planned: 1, completed: 1)
        XCTAssertEqual(segments.count, 1)
        let first = try XCTUnwrap(segments.first)
        XCTAssertEqual(first.startFraction, 0.0)
        XCTAssertTrue(first.isFilled)
    }

    // 3. 四个扇区、前两个已填，起始比例依次为 0 / 0.25 / 0.5 / 0.75
    func testFourSegmentsWithTwoCompleted() {
        let segments = RingGeometry.segments(planned: 4, completed: 2)
        XCTAssertEqual(segments.count, 4)
        XCTAssertEqual(segments.map(\.startFraction), [0.0, 0.25, 0.5, 0.75])
        XCTAssertEqual(segments.map(\.isFilled), [true, true, false, false])
    }

    // 4. 全部完成时每个扇区都已填（6/6）
    func testFullyCompletedRingFillsEverySegment() {
        let segments = RingGeometry.segments(planned: 6, completed: 6)
        XCTAssertEqual(segments.count, 6)
        XCTAssertTrue(segments.allSatisfy(\.isFilled))
    }

    // 5. 负数完成数视为 0，全部不填
    func testNegativeCompletedFillsNothing() {
        let segments = RingGeometry.segments(planned: 3, completed: -3)
        XCTAssertEqual(segments.count, 3)
        XCTAssertFalse(segments.contains(where: \.isFilled))
    }

    // 6. 相邻扇区之间留出间隙：前一个的终点小于后一个的起点
    func testAdjacentSegmentsKeepGap() {
        let segments = RingGeometry.segments(planned: 5, completed: 2)
        for index in 0..<(segments.count - 1) {
            XCTAssertLessThan(segments[index].endFraction, segments[index + 1].startFraction)
        }
    }

    // 7. 每个扇区宽度为正，最后一个不越过整圈
    func testEverySegmentHasPositiveWidthWithinFullCircle() throws {
        let segments = RingGeometry.segments(planned: 7, completed: 3)
        XCTAssertEqual(segments.count, 7)
        for segment in segments {
            XCTAssertGreaterThan(segment.endFraction - segment.startFraction, 0)
        }
        let last = try XCTUnwrap(segments.last)
        XCTAssertLessThanOrEqual(last.endFraction, 1.0)
    }

    // 8. 整体完成度：夹在 0...1，无计划为 0
    func testOverallFraction() {
        XCTAssertEqual(RingGeometry.overallFraction(planned: 4, completed: 3), 0.75)
        XCTAssertEqual(RingGeometry.overallFraction(planned: 0, completed: 5), 0.0)
        XCTAssertEqual(RingGeometry.overallFraction(planned: 4, completed: 9), 1.0)
    }
}
