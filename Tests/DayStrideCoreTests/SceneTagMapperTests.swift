import XCTest
@testable import DayStrideCore

/// SceneTagMapper：关键词顺序、分类归属、阈值兜底与大小写归一。
final class SceneTagMapperTests: XCTestCase {

    // 1. library 高置信度识别为图书馆
    func testLibraryIdentifiedAsStudy() {
        let insight = SceneTagMapper.insight(identifier: "library", confidence: 0.9)
        XCTAssertEqual(insight.tag, "图书馆")
        XCTAssertEqual(insight.category, .study)
        XCTAssertEqual(insight.headline, "识别为：图书馆（学习场景）")
    }

    // 2. bookcase 识别为书架
    func testBookcaseIdentifiedAsShelf() {
        let insight = SceneTagMapper.insight(identifier: "bookcase", confidence: 0.8)
        XCTAssertEqual(insight.tag, "书架")
        XCTAssertEqual(insight.category, .study)
    }

    // 3. notebook 不会被 book 抢走
    func testNotebookWinsOverBook() {
        let insight = SceneTagMapper.insight(identifier: "notebook", confidence: 0.7)
        XCTAssertEqual(insight.tag, "笔记与资料")
        XCTAssertEqual(insight.category, .study)
    }

    // 4. desk 识别为书桌与电脑
    func testDeskIdentifiedAsDeskAndComputer() {
        let insight = SceneTagMapper.insight(identifier: "desk", confidence: 0.6)
        XCTAssertEqual(insight.tag, "书桌与电脑")
        XCTAssertEqual(insight.category, .study)
    }

    // 5. food 归入饮食场景
    func testFoodIdentifiedAsFoodScene() {
        let insight = SceneTagMapper.insight(identifier: "food", confidence: 0.5)
        XCTAssertEqual(insight.tag, "饮食")
        XCTAssertEqual(insight.category, .food)
        XCTAssertEqual(insight.headline, "识别为：饮食（饮食场景）")
    }

    // 6. coffee 归入饮品与咖啡
    func testCoffeeIdentifiedAsDrink() {
        let insight = SceneTagMapper.insight(identifier: "coffee", confidence: 0.4)
        XCTAssertEqual(insight.tag, "饮品与咖啡")
        XCTAssertEqual(insight.category, .food)
    }

    // 7. park 归入户外场景
    func testParkIdentifiedAsOutdoor() {
        let insight = SceneTagMapper.insight(identifier: "park", confidence: 0.5)
        XCTAssertEqual(insight.tag, "户外")
        XCTAssertEqual(insight.category, .outdoor)
        XCTAssertEqual(insight.headline, "识别为：户外（户外场景）")
    }

    // 8. 低置信度走兜底文案
    func testLowConfidenceFallsBackToUnknown() {
        let insight = SceneTagMapper.insight(identifier: "library", confidence: 0.1)
        XCTAssertEqual(insight.tag, "其他场景")
        XCTAssertEqual(insight.category, .other)
        XCTAssertEqual(insight.headline, "识别不出明确场景，照片照样能当打卡证据")
    }

    // 9. 空标识符走兜底文案
    func testEmptyIdentifierFallsBackToUnknown() {
        let insight = SceneTagMapper.insight(identifier: "", confidence: 0.9)
        XCTAssertEqual(insight.tag, "其他场景")
        XCTAssertEqual(insight.category, .other)
    }

    // 10. 大写标识符与全小写结果一致
    func testUppercaseIdentifierMatchesLowercase() {
        let upper = SceneTagMapper.insight(identifier: "BOOKSHELF", confidence: 0.9)
        let lower = SceneTagMapper.insight(identifier: "bookshelf", confidence: 0.9)
        XCTAssertEqual(upper, lower)
        XCTAssertEqual(upper.tag, "书架")
    }

    // 11. 无法归类的标识符给「识别为：其他场景」
    func testUnmatchedIdentifierUsesGenericHeadline() {
        let insight = SceneTagMapper.insight(identifier: "spaceship", confidence: 0.9)
        XCTAssertEqual(insight.tag, "其他场景")
        XCTAssertEqual(insight.category, .other)
        XCTAssertEqual(insight.headline, "识别为：其他场景")
    }
}
