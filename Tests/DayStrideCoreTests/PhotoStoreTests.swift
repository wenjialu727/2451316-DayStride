import XCTest
@testable import DayStrideCore

/// FilePhotoStore：存取、内容去重、删除、重建、排序与文件名格式。
final class PhotoStoreTests: XCTestCase {

    private var directory: URL!
    private var store: FilePhotoStore!

    private let sampleData = Data("daystride-photo-sample".utf8)

    override func setUpWithError() throws {
        try super.setUpWithError()
        directory = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-photo-\(UUID().uuidString)", isDirectory: true)
        store = try FilePhotoStore(directory: directory)
    }

    override func tearDownWithError() throws {
        if let directory = directory {
            try? FileManager.default.removeItem(at: directory)
        }
        store = nil
        directory = nil
        try super.tearDownWithError()
    }

    private func jpgFileCount() throws -> Int {
        let contents = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        return contents.filter { $0.lowercased().hasSuffix(".jpg") }.count
    }

    private func date(day: Int, hour: Int = 10) -> Date {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
        return calendar.date(from: DateComponents(year: 2026, month: 12, day: day, hour: hour, minute: 15, second: 0))!
    }

    // 1. save 后文件存在，load 返回字节完全相同
    func testSaveThenLoadReturnsSameBytes() throws {
        let record = try store.save(data: sampleData, createdAt: date(day: 3))
        let fileURL = directory.appendingPathComponent(record.filename)
        XCTAssertTrue(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertEqual(try store.load(filename: record.filename), sampleData)
    }

    // 2. byteSize 等于输入字节数，contentHash 为 64 位十六进制
    func testRecordReportsSizeAndHash() throws {
        let record = try store.save(data: sampleData, createdAt: date(day: 3))
        XCTAssertEqual(record.byteSize, sampleData.count)
        XCTAssertEqual(record.contentHash.count, 64)
        XCTAssertNotNil(record.contentHash.range(of: "^[0-9a-f]{64}$", options: .regularExpression))
    }

    // 3. 同内容保存两次只产生 1 个文件，第二次返回同一 id
    func testIdenticalContentDeduplicates() throws {
        let first = try store.save(data: sampleData, createdAt: date(day: 3))
        let second = try store.save(data: sampleData, createdAt: date(day: 4))
        XCTAssertEqual(first.id, second.id)
        XCTAssertEqual(try jpgFileCount(), 1)
        XCTAssertEqual(store.allRecords().count, 1)
    }

    // 4. 不同内容产生 2 个文件、2 条记录
    func testDifferentContentCreatesTwoFiles() throws {
        _ = try store.save(data: Data("photo-a".utf8), createdAt: date(day: 3))
        _ = try store.save(data: Data("photo-b".utf8), createdAt: date(day: 4))
        XCTAssertEqual(try jpgFileCount(), 2)
        XCTAssertEqual(store.allRecords().count, 2)
    }

    // 5. delete 后文件与记录都消失
    func testDeleteRemovesFileAndRecord() throws {
        let record = try store.save(data: sampleData, createdAt: date(day: 3))
        try store.delete(filename: record.filename)
        let fileURL = directory.appendingPathComponent(record.filename)
        XCTAssertFalse(FileManager.default.fileExists(atPath: fileURL.path))
        XCTAssertTrue(store.allRecords().isEmpty)
    }

    // 6. delete 不存在的文件抛 notFound
    func testDeleteMissingThrowsNotFound() {
        XCTAssertThrowsError(try store.delete(filename: "missing.jpg")) { error in
            XCTAssertEqual(error as? PhotoStoreError, .notFound)
        }
    }

    // 7. load 不存在的文件抛 notFound
    func testLoadMissingThrowsNotFound() {
        XCTAssertThrowsError(try store.load(filename: "missing.jpg")) { error in
            XCTAssertEqual(error as? PhotoStoreError, .notFound)
        }
    }

    // 8. 空数据 save 抛 emptyData
    func testEmptyDataThrowsEmptyData() {
        XCTAssertThrowsError(try store.save(data: Data(), createdAt: date(day: 3))) { error in
            XCTAssertEqual(error as? PhotoStoreError, .emptyData)
        }
    }

    // 9. 新建目录时目录不存在会被创建
    func testMissingDirectoryIsCreated() throws {
        let nested = FileManager.default.temporaryDirectory
            .appendingPathComponent("daystride-photo-\(UUID().uuidString)/nested", isDirectory: true)
        defer { try? FileManager.default.removeItem(at: nested.deletingLastPathComponent()) }
        var isDirectory: ObjCBool = false
        XCTAssertFalse(FileManager.default.fileExists(atPath: nested.path))
        _ = try FilePhotoStore(directory: nested)
        XCTAssertTrue(FileManager.default.fileExists(atPath: nested.path, isDirectory: &isDirectory))
        XCTAssertTrue(isDirectory.boolValue)
    }

    // 10. 重开 store（同目录新实例）能扫描出既有记录且哈希一致
    func testReopenRebuildsRecords() throws {
        let record = try store.save(data: sampleData, createdAt: date(day: 3))
        let reopened = try FilePhotoStore(directory: directory)
        let records = reopened.allRecords()
        XCTAssertEqual(records.count, 1)
        let scanned = try XCTUnwrap(records.first)
        XCTAssertEqual(scanned.filename, record.filename)
        XCTAssertEqual(scanned.contentHash, record.contentHash)
        XCTAssertEqual(try reopened.load(filename: scanned.filename), sampleData)
    }

    // 11. allRecords 按 createdAt 升序
    func testRecordsSortedByCreatedAt() throws {
        _ = try store.save(data: Data("third".utf8), createdAt: date(day: 5))
        _ = try store.save(data: Data("first".utf8), createdAt: date(day: 2))
        _ = try store.save(data: Data("second".utf8), createdAt: date(day: 4))

        let createdAts = store.allRecords().map { $0.createdAt }
        XCTAssertEqual(createdAts, createdAts.sorted())
        XCTAssertEqual(store.allRecords().count, 3)
    }

    // 12. 文件名格式匹配 yyyyMMdd-HHmmss-<8 位十六进制>.jpg
    func testFilenameFormat() throws {
        let record = try store.save(data: sampleData, createdAt: date(day: 3))
        let pattern = "^[0-9]{8}-[0-9]{6}-[0-9a-f]{8}\\.jpg$"
        XCTAssertNotNil(record.filename.range(of: pattern, options: .regularExpression), record.filename)
        XCTAssertTrue(record.filename.hasPrefix("20261203-101500-"))
    }
}
