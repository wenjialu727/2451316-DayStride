import Foundation

/// 重试策略：默认最多 3 次请求，基础间隔 500ms，线性递增并夹在 0...5000。
public struct RetryPolicy: Sendable, Equatable {
    public let maxAttempts: Int
    public let baseDelayMilliseconds: Int

    public init(maxAttempts: Int = 3, baseDelayMilliseconds: Int = 500) {
        self.maxAttempts = maxAttempts
        self.baseDelayMilliseconds = baseDelayMilliseconds
    }

    /// 第 attempt 次重试前应等待的毫秒数：第 1 次为基础值，之后按 attempt 线性增长。
    public func delayMilliseconds(afterAttempt attempt: Int) -> Int {
        guard attempt > 0 else { return 0 }
        let raw = baseDelayMilliseconds * attempt
        return min(max(raw, 0), 5000)
    }
}
