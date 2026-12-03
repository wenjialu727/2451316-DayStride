import Foundation

/// 云端对话 provider（OpenAI 兼容 chat 接口）。
///
/// 安全约束：apiKey 只用于构造 Authorization 请求头，不进入任何错误、日志或回复文本。
public struct CloudCompanionProvider: CompanionProvider {
    public let layer: ProviderLayer = .cloud

    private let transport: any HTTPTransport
    private let endpoint: URL
    private let apiKey: String
    private let model: String
    private let retryPolicy: RetryPolicy
    private let sleep: @Sendable (Int) async throws -> Void

    /// 默认的重试等待实现。
    public static let defaultSleep: @Sendable (Int) async throws -> Void = { milliseconds in
        guard milliseconds > 0 else { return }
        try await Task.sleep(nanoseconds: UInt64(milliseconds) * 1_000_000)
    }

    public init(
        transport: any HTTPTransport,
        endpoint: URL,
        apiKey: String,
        model: String,
        retryPolicy: RetryPolicy = RetryPolicy(),
        sleep: @escaping @Sendable (Int) async throws -> Void = CloudCompanionProvider.defaultSleep
    ) {
        self.transport = transport
        self.endpoint = endpoint
        self.apiKey = apiKey
        self.model = model
        self.retryPolicy = retryPolicy
        self.sleep = sleep
    }

    public func respond(to context: CompanionContext, userMessage: String) async throws -> CompanionReply {
        let request = makeRequest(context: context, userMessage: userMessage)
        let maxAttempts = max(1, retryPolicy.maxAttempts)
        var attempt = 1

        while true {
            let response: HTTPResponse
            do {
                response = try await transport.send(request)
            } catch let transportError as TransportError {
                switch transportError {
                case .timedOut:
                    if attempt >= maxAttempts { throw ProviderError.timeout }
                case .notConnected:
                    if attempt >= maxAttempts { throw ProviderError.unavailable }
                case .invalidResponse:
                    throw ProviderError.unavailable
                }
                try await sleep(retryPolicy.delayMilliseconds(afterAttempt: attempt))
                attempt += 1
                continue
            } catch {
                throw ProviderError.unavailable
            }

            switch response.statusCode {
            case 200..<300:
                let text = try Self.parseContent(from: response.body)
                return CompanionReply(text: text, layer: .cloud, isFallback: false)
            case 401, 403:
                throw ProviderError.unavailable
            case 429, 500...599:
                if attempt >= maxAttempts { throw ProviderError.unavailable }
                try await sleep(retryPolicy.delayMilliseconds(afterAttempt: attempt))
                attempt += 1
            default:
                throw ProviderError.unavailable
            }
        }
    }

    // MARK: - 请求构造

    private struct ChatMessage: Codable {
        let role: String
        let content: String
    }

    private struct ChatRequestBody: Codable {
        let model: String
        let stream: Bool
        let messages: [ChatMessage]
    }

    private func makeRequest(context: CompanionContext, userMessage: String) -> HTTPRequest {
        let body = ChatRequestBody(
            model: model,
            stream: false,
            messages: [
                ChatMessage(role: "system", content: Self.systemPrompt(for: context)),
                ChatMessage(role: "user", content: userMessage)
            ]
        )
        let data = try? JSONEncoder().encode(body)
        return HTTPRequest(
            url: endpoint,
            method: "POST",
            headers: [
                "content-type": "application/json",
                "Authorization": "Bearer \(apiKey)"
            ],
            body: data
        )
    }

    /// 只陈述字段有值的事实；完成度为 nil 时不出现「完成度」字样。
    private static func systemPrompt(for context: CompanionContext) -> String {
        var facts: [String] = []
        if let rate = context.todayCompletionRate {
            facts.append("今日完成度 \(Int((rate * 100).rounded()))%")
        }
        if context.plannedUnitCount > 0 {
            facts.append("今日计划 \(context.plannedUnitCount) 个单元")
        }
        if context.checkedInUnitCount > 0 {
            facts.append("今日已打卡 \(context.checkedInUnitCount) 个单元")
        }
        if context.streakDays > 0 {
            facts.append("已连续打卡 \(context.streakDays) 天")
        }
        if !context.recentSubjects.isEmpty {
            facts.append("最近打卡科目：\(context.recentSubjects.joined(separator: "、"))")
        }
        let factText = facts.isEmpty ? "当前没有可陈述的统计事实。" : facts.joined(separator: "；") + "。"
        return "你是日拱的学习陪伴助手，只依据下列事实回应，不编造数据，不给医学或心理诊断。" + factText
    }

    // MARK: - 响应解析

    private struct ChatResponseBody: Decodable {
        struct Choice: Decodable {
            struct Message: Decodable {
                let content: String?
            }
            let message: Message?
        }
        let choices: [Choice]?
    }

    private static func parseContent(from body: Data) throws -> String {
        guard
            let payload = try? JSONDecoder().decode(ChatResponseBody.self, from: body),
            let choices = payload.choices,
            let first = choices.first,
            let content = first.message?.content
        else {
            throw ProviderError.emptyOutput
        }
        let trimmed = content.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ProviderError.emptyOutput }
        return trimmed
    }
}
