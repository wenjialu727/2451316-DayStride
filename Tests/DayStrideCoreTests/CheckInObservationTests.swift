import XCTest
@testable import DayStrideCore

/// 端侧观察结果落库：旧数据兼容、往返、服务透传、幂等不覆盖、历史摘要拼接。
final class CheckInObservationTests: XCTestCase {

    private var temporaryDirectory: URL!

    override func setUpWithError() throws {
        temporaryDirectory = FileManager.default.temporaryDirectory
            .appendingPathComponent("DayStrideObservationTests-\(UUID().uuidString)", isDirectory: true)
        try FileManager.default.createDirectory(at: temporaryDirectory, withIntermediateDirectories: true)
    }

    override func tearDownWithError() throws {
        if let temporaryDirectory {
            try? FileManager.default.removeItem(at: temporaryDirectory)
        }
        temporaryDirectory = nil
    }

    // 1. 旧 JSON 缺两个新键时解出 nil
    func testLegacyJSONWithoutObservationKeysDecodesToNil() throws {
        let habitId = UUID()
        let checkInId = UUID()
        let json = """
        {
          "id": "\(checkInId.uuidString)",
          "habitId": "\(habitId.uuidString)",
          "date": "2026-12-03T08:10:00Z",
          "text": "第三章极限",
          "photoReference": "photo-1.jpg",
          "category": "study"
        }
        """
        let data = try XCTUnwrap(json.data(using: .utf8))

        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        let checkIn = try decoder.decode(CheckIn.self, from: data)

        XCTAssertNil(checkIn.sceneTag)
        XCTAssertNil(checkIn.ocrExcerpt)
        XCTAssertEqual(checkIn.text, "第三章极限")
        XCTAssertEqual(checkIn.photoReference, "photo-1.jpg")
    }

    // 2. 编码再解码后两项观察结果原样保留
    func testObservationKeysRoundTrip() throws {
        let original = CheckIn(
            habitId: UUID(),
            date: Date(timeIntervalSince1970: 1_800_000_000),
            text: "完成",
            photoReference: nil,
            category: nil,
            sceneTag: "学习场景",
            ocrExcerpt: "第三章极限"
        )

        let data = try JSONEncoder().encode(original)
        let decoded = try JSONDecoder().decode(CheckIn.self, from: data)

        XCTAssertEqual(decoded.sceneTag, "学习场景")
        XCTAssertEqual(decoded.ocrExcerpt, "第三章极限")
    }

    // 3. 服务把 draft 里的两项观察结果写进打卡记录
    func testServicePassesObservationToStoredCheckIn() throws {
        let checkIns = InMemoryCheckInStore()
        let plans = InMemoryHabitPlanStore()
        let photos = try FilePhotoStore(directory: temporaryDirectory)
        let service = CheckInService(checkIns: checkIns, plans: plans, photos: photos)
        let habitId = UUID()

        _ = try service.record(
            CheckInDraft(
                habitId: habitId,
                date: Date(timeIntervalSince1970: 1_800_000_000),
                text: "完成",
                photoData: nil,
                category: nil,
                sceneTag: "学习场景",
                ocrExcerpt: "第三章极限"
            )
        )

        let stored = try XCTUnwrap(checkIns.allCheckIns().first)
        XCTAssertEqual(stored.habitId, habitId)
        XCTAssertEqual(stored.sceneTag, "学习场景")
        XCTAssertEqual(stored.ocrExcerpt, "第三章极限")
    }

    // 4. 同日同习惯重复打卡保留首次的观察结果
    func testIdempotentRecordKeepsFirstObservation() throws {
        let checkIns = InMemoryCheckInStore()
        let plans = InMemoryHabitPlanStore()
        let photos = try FilePhotoStore(directory: temporaryDirectory)
        let service = CheckInService(checkIns: checkIns, plans: plans, photos: photos)
        let habitId = UUID()
        let date = Date(timeIntervalSince1970: 1_800_000_000)

        _ = try service.record(
            CheckInDraft(
                habitId: habitId,
                date: date,
                text: "完成",
                photoData: nil,
                category: nil,
                sceneTag: "学习场景",
                ocrExcerpt: "第三章极限"
            )
        )
        let second = try service.record(
            CheckInDraft(
                habitId: habitId,
                date: date,
                text: "又打卡一次",
                photoData: nil,
                category: nil,
                sceneTag: "饮食场景",
                ocrExcerpt: "咖啡"
            )
        )

        XCTAssertFalse(second.wasCreated)
        let all = checkIns.allCheckIns()
        XCTAssertEqual(all.count, 1)
        let stored = try XCTUnwrap(all.first)
        XCTAssertEqual(stored.sceneTag, "学习场景")
        XCTAssertEqual(stored.ocrExcerpt, "第三章极限")
    }

    // 5. 历史摘要按三种组合拼接
    func testObservationSummaryVariants() {
        let both = CheckInHistoryEntry(
            id: UUID(),
            subject: "数学",
            text: "完成",
            photoReference: nil,
            checkedAt: Date(),
            sceneTag: "学习场景",
            ocrExcerpt: "第三章极限"
        )
        XCTAssertEqual(both.observationSummary, "学习场景 · 第三章极限")

        let tagOnly = CheckInHistoryEntry(
            id: UUID(),
            subject: "数学",
            text: "完成",
            photoReference: nil,
            checkedAt: Date(),
            sceneTag: "学习场景"
        )
        XCTAssertEqual(tagOnly.observationSummary, "学习场景")

        let ocrOnly = CheckInHistoryEntry(
            id: UUID(),
            subject: "数学",
            text: "完成",
            photoReference: nil,
            checkedAt: Date(),
            ocrExcerpt: "第三章极限"
        )
        XCTAssertEqual(ocrOnly.observationSummary, "照片文字 第三章极限")

        let neither = CheckInHistoryEntry(
            id: UUID(),
            subject: "数学",
            text: "完成",
            photoReference: nil,
            checkedAt: Date()
        )
        XCTAssertNil(neither.observationSummary)
    }
}
