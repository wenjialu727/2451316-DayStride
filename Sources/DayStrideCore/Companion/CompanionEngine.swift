import Foundation

/// 对话编排：按顺序尝试各层 provider，失败时逐级降级，永不 throw。
public struct CompanionEngine: Sendable {
    /// 全部层级与 fallback 都失败时的固定回复，不拼接任何未经验证的数据。
    public static let constantFallbackReply = CompanionReply(
        text: "今天先把最小的一件事做完就好。",
        layer: .template,
        isFallback: true
    )

    private let providers: [any CompanionProvider]
    private let fallback: any CompanionProvider

    public init(providers: [any CompanionProvider], fallback: any CompanionProvider) {
        self.providers = providers
        self.fallback = fallback
    }

    /// 严格按顺序尝试，返回首个成功且文本非空的回复；全部失败时返回 fallback 或常量回复。
    public func reply(to context: CompanionContext, userMessage: String) async -> CompanionReply {
        for provider in providers {
            if let reply = await attempt(provider, context: context, userMessage: userMessage) {
                return reply
            }
        }
        if let reply = await attempt(fallback, context: context, userMessage: userMessage) {
            return reply
        }
        return Self.constantFallbackReply
    }

    /// 单次尝试：抛错或空白文本都视为失败，返回 nil。
    private func attempt(
        _ provider: any CompanionProvider,
        context: CompanionContext,
        userMessage: String
    ) async -> CompanionReply? {
        do {
            let reply = try await provider.respond(to: context, userMessage: userMessage)
            let trimmed = reply.text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : reply
        } catch {
            return nil
        }
    }
}
