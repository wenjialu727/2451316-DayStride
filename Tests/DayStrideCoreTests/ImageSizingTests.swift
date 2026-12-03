import XCTest
@testable import DayStrideCore

/// ImageSizing：缩略图等比缩放 / 不放大，压缩质量边界与单调性。
final class ImageSizingTests: XCTestCase {

    // 13. 长边缩到 maxEdge 且比例保持（4000x3000 → 1200x900）
    func testThumbnailScalesLongEdge() {
        let size = ImageSizing.thumbnailSize(width: 4000, height: 3000, maxEdge: 1200)
        XCTAssertEqual(size.width, 1200)
        XCTAssertEqual(size.height, 900)
    }

    // 14. 不放大（100x80 → maxEdge 1200 返回 100x80）
    func testThumbnailDoesNotUpscale() {
        let size = ImageSizing.thumbnailSize(width: 100, height: 80, maxEdge: 1200)
        XCTAssertEqual(size.width, 100)
        XCTAssertEqual(size.height, 80)
    }

    // 15. 压缩质量：目标 >= 原图为 1.0；目标极小为 0.3；中间目标单调下降
    func testCompressionQualityBoundsAndMonotonicity() {
        XCTAssertEqual(ImageSizing.compressionQuality(originalBytes: 1000, targetBytes: 1000), 1.0)
        XCTAssertEqual(ImageSizing.compressionQuality(originalBytes: 1000, targetBytes: 2000), 1.0)
        XCTAssertEqual(ImageSizing.compressionQuality(originalBytes: 1000, targetBytes: 1), 0.3)

        let looser = ImageSizing.compressionQuality(originalBytes: 1000, targetBytes: 800)
        let tighter = ImageSizing.compressionQuality(originalBytes: 1000, targetBytes: 500)
        XCTAssertGreaterThanOrEqual(looser, tighter)
        XCTAssertLessThanOrEqual(looser, 1.0)
        XCTAssertGreaterThanOrEqual(tighter, 0.3)
    }

    func testNonPositiveInputsClampToLowerBound() {
        XCTAssertEqual(ImageSizing.compressionQuality(originalBytes: 0, targetBytes: 100), 0.3)
        XCTAssertEqual(ImageSizing.compressionQuality(originalBytes: 100, targetBytes: 0), 0.3)
    }

    func testThumbnailNeverProducesZeroSides() {
        let size = ImageSizing.thumbnailSize(width: 4000, height: 10, maxEdge: 100)
        XCTAssertGreaterThanOrEqual(size.width, 1)
        XCTAssertGreaterThanOrEqual(size.height, 1)
    }
}
