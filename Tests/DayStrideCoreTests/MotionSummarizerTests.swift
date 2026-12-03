import XCTest
@testable import DayStrideCore

/// MotionSummarizer：档位边界、负步数归一、活动类型对鼓励项的影响、标签映射。
final class MotionSummarizerTests: XCTestCase {

    private let referenceDate = Date(timeIntervalSince1970: 1_800_000_000)

    private func snapshot(steps: Int, activity: MotionActivityKind? = nil) -> MotionSnapshot {
        MotionSnapshot(steps: steps, activity: activity, capturedAt: referenceDate)
    }

    // 1. 步数 0 走低档文案，且不鼓励打卡
    func testZeroStepsUsesLowTierWithoutEncouragement() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 0))
        XCTAssertEqual(summary.headline, "今天只走了 0 步，起来动一动")
        XCTAssertFalse(summary.encouragesCheckIn)
    }

    // 2. 步数 2999 且无活动仍为低档
    func testBelowThresholdWithoutActivityIsLowTier() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 2999))
        XCTAssertEqual(summary.headline, "今天只走了 2999 步，起来动一动")
        XCTAssertFalse(summary.encouragesCheckIn)
    }

    // 3. 步数 3000 进入中档并鼓励打卡
    func testThresholdStepsUseMiddleTier() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 3000))
        XCTAssertEqual(summary.headline, "今天已走 3000 步，再走一走就达标")
        XCTAssertTrue(summary.encouragesCheckIn)
    }

    // 4. 步数 5999 仍为中档
    func testJustBelowGoalStaysMiddleTier() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 5999))
        XCTAssertEqual(summary.headline, "今天已走 5999 步，再走一走就达标")
        XCTAssertTrue(summary.encouragesCheckIn)
    }

    // 5. 步数 6000 进入达标档
    func testGoalStepsUseHighTier() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 6000))
        XCTAssertEqual(summary.headline, "今天已走 6000 步，活动量达标")
        XCTAssertTrue(summary.encouragesCheckIn)
    }

    // 6. 负步数按 0 处理
    func testNegativeStepsAreClampedToZero() {
        let summary = MotionSummarizer.summarize(snapshot(steps: -5))
        XCTAssertEqual(summary.steps, 0)
        XCTAssertEqual(summary.headline, "今天只走了 0 步，起来动一动")
        XCTAssertFalse(summary.encouragesCheckIn)
    }

    // 7. 步数很少但活动为步行时鼓励打卡
    func testWalkingActivityEncouragesCheckIn() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 10, activity: .walking))
        XCTAssertEqual(summary.steps, 10)
        XCTAssertEqual(summary.activity, .walking)
        XCTAssertTrue(summary.encouragesCheckIn)
    }

    // 8. 步数很少且静坐时不鼓励打卡
    func testStationaryActivityDoesNotEncourageCheckIn() {
        let summary = MotionSummarizer.summarize(snapshot(steps: 10, activity: .stationary))
        XCTAssertFalse(summary.encouragesCheckIn)
    }

    // 9. 活动类型标签映射
    func testActivityLabels() {
        XCTAssertEqual(MotionActivityKind.walking.label, "步行")
        XCTAssertEqual(MotionActivityKind.unknown.label, "活动")
    }
}
