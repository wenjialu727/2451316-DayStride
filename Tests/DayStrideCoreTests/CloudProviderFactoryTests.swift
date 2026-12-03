import XCTest
@testable import DayStrideCore

/// 记录请求并返回固定 OpenAI 兼容响应的传输桩。
private final class RecordingTransport: HTTPTransport, @unchecked Sendable {
    private(set) var requests: [HTTPRequest] = []

    private static let responseBody = Data(
        #"{"choices":[{"message":{"content":"这套计划可以，先做完第一项。"}}]}"#.utf8
    )

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        requests.append(request)
        return HTTPResponse(statusCode: 200, body: Self.responseBody)
    }
}

/// CloudProviderFactory：输入合法性判断与构造结果。
final class CloudProviderFactoryTests: XCTestCase {

    private func makeContext() -> CompanionContext {
        CompanionContext(
            todayCompletionRate: 0.5,
            streakDays: 2,
            plannedUnitCount: 2,
            checkedInUnitCount: 1,
            recentSubjects: ["数学"]
        )
    }

    // 1. 空字符串密钥 → nil
    func testEmptyKeyReturnsNil() {
        XCTAssertNil(CloudProviderFactory.makeProvider(apiKey: ""))
    }

    // 2. 纯空白密钥 → nil
    func testBlankKeyReturnsNil() {
        XCTAssertNil(CloudProviderFactory.makeProvider(apiKey: "   \n\t "))
    }

    // 3. 不可解析的端点 → nil
    func testInvalidEndpointReturnsNil() {
        XCTAssertNil(
            CloudProviderFactory.makeProvider(apiKey: "test-key-value", endpointString: "not a url")
        )
    }

    // 4. 非 https 端点 → nil
    func testNonHTTPSchemeReturnsNil() {
        XCTAssertNil(
            CloudProviderFactory.makeProvider(
                apiKey: "test-key-value",
                endpointString: "http://api.deepseek.com/chat/completions"
            )
        )
    }

    // 5. 空 model → nil
    func testEmptyModelReturnsNil() {
        XCTAssertNil(CloudProviderFactory.makeProvider(apiKey: "test-key-value", model: "  "))
    }

    // 6. 合法输入 → 非 nil，layer 为 cloud
    func testValidInputReturnsCloudProvider() throws {
        let provider = try XCTUnwrap(CloudProviderFactory.makeProvider(apiKey: "test-key-value"))
        XCTAssertEqual(provider.layer, .cloud)
    }

    // 7. 桩传输收到一次请求，URL 与 Authorization 头符合预期
    func testRequestCarriesEndpointAndBearerHeader() async throws {
        let transport = RecordingTransport()
        let endpointString = "https://example.com/chat/completions"
        let provider = try XCTUnwrap(
            CloudProviderFactory.makeProvider(
                apiKey: "test-key-value",
                endpointString: endpointString,
                transport: transport
            )
        )

        _ = try await provider.respond(to: makeContext(), userMessage: "今天怎么安排")

        XCTAssertEqual(transport.requests.count, 1)
        let request = try XCTUnwrap(transport.requests.first)
        XCTAssertEqual(request.url, URL(string: endpointString))
        let authorization = try XCTUnwrap(request.headers["Authorization"])
        XCTAssertTrue(authorization.hasPrefix("Bearer"))
    }
}
