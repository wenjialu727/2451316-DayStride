import XCTest
@testable import DayStrideCore

/// ThumbnailSizing：点尺寸乘屏幕倍率，并对零与负值兜底。
final class ThumbnailSizingTests: XCTestCase {

    // 1. 44 点 × 3 倍 = 132 像素
    func testThreeTimesScale() {
        XCTAssertEqual(ThumbnailSizing.maxPixelSize(pointSize: 44, scale: 3), 132)
    }

    // 2. 44 点 × 1 倍 = 44 像素
    func testSingleScale() {
        XCTAssertEqual(ThumbnailSizing.maxPixelSize(pointSize: 44, scale: 1), 44)
    }

    // 3. 零尺寸与零倍率都按 1 处理
    func testZeroInputsFallBackToOne() {
        XCTAssertEqual(ThumbnailSizing.maxPixelSize(pointSize: 0, scale: 0), 1)
    }
}
