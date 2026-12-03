import XCTest
@testable import DayStrideCore

/// 桩传输：按序返回预设响应或抛错，并记录收到的请求。
final class StubTransport: HTTPTransport, @unchecked Sendable {
    private let lock = NSLock()
    private var outcomes: [Result<HTTPResponse, TransportError>]
    private var requests: [HTTPRequest] = []

    init(outcomes: [Result<HTTPResponse, TransportError>]) {
        self.outcomes = outcomes
    }

    /// 同步取下一个预设结果：只有一个结果时重复使用，便于测「持续失败」。
    private func nextOutcome(for request: HTTPRequest) -> Result<HTTPResponse, TransportError> {
        lock.lock()
        defer { lock.unlock() }
        requests.append(request)
        if outcomes.count > 1 {
            return outcomes.removeFirst()
        }
        return outcomes.first ?? .failure(.invalidResponse)
    }

    func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        let outcome = nextOutcome(for: request)
        return try outcome.get()
    }

    var recordedRequests: [HTTPRequest] {
        lock.lock()
        defer { lock.unlock() }
        return requests
    }
}

/// CloudCompanionProvider：请求构造、系统提示事实、响应解析、重试语义与密钥不外泄。
final class CloudCompanionProviderTests: XCTestCase {

    private let apiKey = "test-key-should-not-leak"
    private let model = "deepseek-chat"
    private let endpoint = URL(string: "https://example.invalid/chat/completions")!

    private func makeContext(rate: Double?) -> CompanionContext {
        CompanionContext(
            todayCompletionRate: rate,
            streakDays: 3,
            plannedUnitCount: 2,
            checkedInUnitCount: 1,
            recentSubjects: ["数学"]
        )
    }

    private func makeProvider(
        transport: StubTransport,
        policy: RetryPolicy = RetryPolicy()
    ) -> CloudCompanionProvider {
        CloudCompanionProvider(
            transport: transport,
            endpoint: endpoint,
            apiKey: apiKey,
            model: model,
            retryPolicy: policy,
            sleep: { _ in }
        )
    }

    private func success(_ content: String) -> HTTPResponse {
        let json = "{\"choices\":[{\"message\":{\"content\":\"\(content)\"}}]}"
        return HTTPResponse(statusCode: 200, body: Data(json.utf8))
    }

    private func status(_ code: Int) -> HTTPResponse {
        HTTPResponse(statusCode: code, body: Data("{\"error\":\"x\"}".utf8))
    }

    private func failWith(_ error: TransportError) -> Result<HTTPResponse, TransportError> {
        .failure(error)
    }

    private func requestBodyJSON(_ transport: StubTransport) throws -> [String: Any] {
        let request = try XCTUnwrap(transport.recordedRequests.first)
        let body = try XCTUnwrap(request.body)
        return try XCTUnwrap(JSONSerialization.jsonObject(with: body) as? [String: Any])
    }

    // 1. 请求体 JSON 含 model、stream=false、两条 messages（system 在前、user 在后）
    func testRequestBodyStructure() async throws {
        let transport = StubTransport(outcomes: [.success(success("好"))])
        let provider = makeProvider(transport: transport)
        _ = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")

        let json = try requestBodyJSON(transport)
        XCTAssertEqual(json["model"] as? String, model)
        XCTAssertEqual(json["stream"] as? Bool, false)
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        XCTAssertEqual(messages.count, 2)
        XCTAssertEqual(messages[0]["role"] as? String, "system")
        XCTAssertEqual(messages[1]["role"] as? String, "user")
        XCTAssertEqual(messages[1]["content"] as? String, "你好")
        XCTAssertEqual(transport.recordedRequests.first?.method, "POST")
    }

    // 2. 请求头含 Authorization: Bearer <key>，content-type 为 application/json
    func testRequestHeaders() async throws {
        let transport = StubTransport(outcomes: [.success(success("好"))])
        let provider = makeProvider(transport: transport)
        _ = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")

        let headers = try XCTUnwrap(transport.recordedRequests.first?.headers)
        XCTAssertEqual(headers["Authorization"], "Bearer test-key-should-not-leak")
        XCTAssertEqual(headers["content-type"], "application/json")
    }

    // 3. 系统提示包含完成度事实（todayCompletionRate 非 nil 时）
    func testSystemPromptContainsCompletionWhenAvailable() async throws {
        let transport = StubTransport(outcomes: [.success(success("好"))])
        let provider = makeProvider(transport: transport)
        _ = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")

        let json = try requestBodyJSON(transport)
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        let system = try XCTUnwrap(messages[0]["content"] as? String)
        XCTAssertTrue(system.contains("完成度"))
    }

    // 4. 系统提示不含「完成度」字样（todayCompletionRate 为 nil 时）
    func testSystemPromptOmitsCompletionWhenNil() async throws {
        let transport = StubTransport(outcomes: [.success(success("好"))])
        let provider = makeProvider(transport: transport)
        _ = try await provider.respond(to: makeContext(rate: nil), userMessage: "你好")

        let json = try requestBodyJSON(transport)
        let messages = try XCTUnwrap(json["messages"] as? [[String: Any]])
        let system = try XCTUnwrap(messages[0]["content"] as? String)
        XCTAssertFalse(system.contains("完成度"))
    }

    // 5. 正常响应解析出 content 并返回 .cloud 层、isFallback 为 false
    func testSuccessfulResponse() async throws {
        let transport = StubTransport(outcomes: [.success(success("云端回复"))])
        let provider = makeProvider(transport: transport)
        let reply = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")

        XCTAssertEqual(reply.text, "云端回复")
        XCTAssertEqual(reply.layer, .cloud)
        XCTAssertFalse(reply.isFallback)
    }

    // 6. content 前后带空白的响应被 trim 后返回
    func testContentIsTrimmed() async throws {
        let transport = StubTransport(outcomes: [.success(success("  有内容  "))])
        let provider = makeProvider(transport: transport)
        let reply = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")
        XCTAssertEqual(reply.text, "有内容")
    }

    // 7. choices 缺失 → emptyOutput
    func testMissingChoicesYieldsEmptyOutput() async {
        let transport = StubTransport(outcomes: [.success(HTTPResponse(statusCode: 200, body: Data("{\"model\":\"x\"}".utf8)))])
        let provider = makeProvider(transport: transport)
        await assertError(.emptyOutput) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
        XCTAssertEqual(transport.recordedRequests.count, 1)
    }

    // 8. content 为空字符串 → emptyOutput
    func testEmptyContentYieldsEmptyOutput() async {
        let transport = StubTransport(outcomes: [.success(success(""))])
        let provider = makeProvider(transport: transport)
        await assertError(.emptyOutput) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
    }

    // 9. 非 JSON 响应体 → emptyOutput
    func testNonJSONBodyYieldsEmptyOutput() async {
        let transport = StubTransport(outcomes: [.success(HTTPResponse(statusCode: 200, body: Data("not json".utf8)))])
        let provider = makeProvider(transport: transport)
        await assertError(.emptyOutput) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
    }

    // 10. 401 → unavailable 且只发一次请求（不重试）
    func testUnauthorizedNotRetried() async {
        let transport = StubTransport(outcomes: [.success(status(401))])
        let provider = makeProvider(transport: transport)
        await assertError(.unavailable) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
        XCTAssertEqual(transport.recordedRequests.count, 1)
    }

    // 11. 429 后成功 → 最终返回成功文本，请求次数为 2
    func testRateLimitThenSuccess() async throws {
        let transport = StubTransport(outcomes: [.success(status(429)), .success(success("恢复成功"))])
        let provider = makeProvider(transport: transport)
        let reply = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")
        XCTAssertEqual(reply.text, "恢复成功")
        XCTAssertEqual(transport.recordedRequests.count, 2)
    }

    // 12. 连续 429 达 maxAttempts → unavailable，请求次数等于 maxAttempts
    func testRateLimitExhausted() async {
        let policy = RetryPolicy(maxAttempts: 3, baseDelayMilliseconds: 10)
        let transport = StubTransport(outcomes: [.success(status(429))])
        let provider = makeProvider(transport: transport, policy: policy)
        await assertError(.unavailable) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
        XCTAssertEqual(transport.recordedRequests.count, 3)
    }

    // 13. 5xx 一次后成功 → 返回成功文本
    func testServerErrorThenSuccess() async throws {
        let transport = StubTransport(outcomes: [.success(status(503)), .success(success("重试成功"))])
        let provider = makeProvider(transport: transport)
        let reply = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")
        XCTAssertEqual(reply.text, "重试成功")
        XCTAssertEqual(transport.recordedRequests.count, 2)
    }

    // 14. 传输抛 .timedOut 且用尽重试 → timeout
    func testTimeoutExhausted() async {
        let transport = StubTransport(outcomes: [failWith(.timedOut)])
        let provider = makeProvider(transport: transport)
        await assertError(.timeout) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
        XCTAssertEqual(transport.recordedRequests.count, 3)
    }

    // 15. 传输抛 .notConnected 且用尽重试 → unavailable
    func testNotConnectedExhausted() async {
        let transport = StubTransport(outcomes: [failWith(.notConnected)])
        let provider = makeProvider(transport: transport)
        await assertError(.unavailable) {
            try await provider.respond(to: self.makeContext(rate: 0.5), userMessage: "你好")
        }
        XCTAssertEqual(transport.recordedRequests.count, 3)
    }

    // 16. 任何失败路径的错误与回复文本都不含注入的 apiKey 片段
    func testAPIKeyNeverLeaks() async throws {
        let failureCases: [[Result<HTTPResponse, TransportError>]] = [
            [.success(status(401))],
            [.success(status(500))],
            [failWith(.timedOut)],
            [failWith(.notConnected)]
        ]
        for outcomes in failureCases {
            let transport = StubTransport(outcomes: outcomes)
            let provider = makeProvider(transport: transport)
            do {
                let reply = try await provider.respond(to: makeContext(rate: 0.5), userMessage: "你好")
                XCTAssertFalse(reply.text.contains(apiKey))
            } catch {
                XCTAssertFalse(String(describing: error).contains(apiKey))
                XCTAssertFalse("\(error)".contains(apiKey))
            }
        }

        let successTransport = StubTransport(outcomes: [.success(success("正常回复"))])
        let successProvider = makeProvider(transport: successTransport)
        let reply = try await successProvider.respond(to: makeContext(rate: 0.5), userMessage: "你好")
        XCTAssertFalse(reply.text.contains(apiKey))
    }

    /// 断言抛出指定 ProviderError。
    private func assertError(
        _ expected: ProviderError,
        file: StaticString = #file,
        line: UInt = #line,
        _ operation: () async throws -> CompanionReply
    ) async {
        do {
            _ = try await operation()
            XCTFail("预期抛出 \(expected)", file: file, line: line)
        } catch {
            XCTAssertEqual(error as? ProviderError, expected, file: file, line: line)
        }
    }
}
