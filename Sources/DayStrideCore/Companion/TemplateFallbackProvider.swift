import Foundation

/// 模板兜底 provider：纯本地规则生成，只使用 context 中已有的事实。
///
/// 信息边界：不虚构科目与数据、不输出数字与百分比、不给医学或心理诊断结论。
public struct TemplateFallbackProvider: CompanionProvider {
    public let layer: ProviderLayer = .template

    private static let maxLength = 200

    public init() {}

    public func respond(to context: CompanionContext, userMessage: String) async throws -> CompanionReply {
        let trimmed = userMessage.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { throw ProviderError.emptyOutput }

        let text = String(composeText(for: context).prefix(Self.maxLength))
        return CompanionReply(text: text, layer: .template, isFallback: true)
    }

    /// 仅按完成度定性描述，不输出任何数值，避免被误读为经统计的事实。
    private func composeText(for context: CompanionContext) -> String {
        guard let rate = context.todayCompletionRate else {
            return "今天还没有安排计划，可以先定一个最小的目标。"
        }
        if rate >= 1.0 {
            return "今天的计划全部完成了，给这份坚持留一点肯定。"
        }
        if rate <= 0.0 {
            return "今天有计划但还没有打卡，先从最小的一件事开始就好。"
        }
        return "今天的计划已经推进了一部分，继续把手头的小事做完就好。"
    }
}
