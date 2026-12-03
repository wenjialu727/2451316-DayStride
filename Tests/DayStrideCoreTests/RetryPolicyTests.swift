import XCTest
@testable import DayStrideCore

/// RetryPolicy：线性递增与 5000 上限。
final class RetryPolicyTests: XCTestCase {

    func testDelayGrowsLinearly() {
        let policy = RetryPolicy(maxAttempts: 3, baseDelayMilliseconds: 500)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 1), 500)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 2), 1000)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 3), 1500)
    }

    func testDelayIsClampedToUpperBound() {
        let policy = RetryPolicy(maxAttempts: 5, baseDelayMilliseconds: 3000)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 1), 3000)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 2), 5000)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 5), 5000)
        XCTAssertEqual(policy.delayMilliseconds(afterAttempt: 0), 0)
    }
}
