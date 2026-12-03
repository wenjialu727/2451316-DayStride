import XCTest
@testable import DayStrideCore

/// 数据契约：RecognizedLine 与 PhotoRecord 的 Codable 往返。
final class PhotoRecordTests: XCTestCase {

    // 16. RecognizedLine Codable 往返相等
    func testRecognizedLineRoundTrip() throws {
        let line = RecognizedLine(text: "第三章 极限", confidence: 0.92)
        let data = try JSONEncoder().encode(line)
        let decoded = try JSONDecoder().decode(RecognizedLine.self, from: data)
        XCTAssertEqual(decoded, line)
        XCTAssertEqual(decoded.text, "第三章 极限")
    }

    func testPhotoRecordRoundTrip() throws {
        let record = PhotoRecord(
            id: UUID(),
            filename: "20261203-101500-a1b2c3d4.jpg",
            createdAt: Date(timeIntervalSince1970: 1_764_729_300),
            byteSize: 1024,
            contentHash: String(repeating: "a", count: 64)
        )
        let data = try JSONEncoder().encode(record)
        let decoded = try JSONDecoder().decode(PhotoRecord.self, from: data)
        XCTAssertEqual(decoded, record)
        XCTAssertEqual(decoded.contentHash.count, 64)
    }
}
