import XCTest
@testable import DayStrideCore

/// 数据契约：CompanionContext 与 CompanionReply 的 Codable 往返。
final class CompanionReplyTests: XCTestCase {

    // 12. CompanionReply 与 CompanionContext Codable 往返相等
    func testContextAndReplyRoundTrip() throws {
        let context = CompanionContext(
            todayCompletionRate: 0.5,
            streakDays: 4,
            plannedUnitCount: 2,
            checkedInUnitCount: 1,
            recentSubjects: ["数学", "英语"]
        )
        let contextData = try JSONEncoder().encode(context)
        let decodedContext = try JSONDecoder().decode(CompanionContext.self, from: contextData)
        XCTAssertEqual(decodedContext, context)

        let reply = CompanionReply(text: "今天已经推进了一部分，继续就好。", layer: .onDevice, isFallback: false)
        let replyData = try JSONEncoder().encode(reply)
        let decodedReply = try JSONDecoder().decode(CompanionReply.self, from: replyData)
        XCTAssertEqual(decodedReply, reply)
        XCTAssertEqual(decodedReply.layer, .onDevice)
        XCTAssertFalse(decodedReply.isFallback)
    }

    func testContextNilRateRoundTrips() throws {
        let context = CompanionContext(
            todayCompletionRate: nil,
            streakDays: 0,
            plannedUnitCount: 0,
            checkedInUnitCount: 0,
            recentSubjects: []
        )
        let data = try JSONEncoder().encode(context)
        let decoded = try JSONDecoder().decode(CompanionContext.self, from: data)
        XCTAssertEqual(decoded, context)
        XCTAssertNil(decoded.todayCompletionRate)
    }
}
