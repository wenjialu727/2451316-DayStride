import Foundation

/// 对话层错误类型。
public enum ProviderError: Error, Equatable, Sendable {
    /// 产生的内容为空，不可交付。
    case emptyOutput
    /// 该层当前不可用（未配置、未加载等）。
    case unavailable
    /// 该层超时。
    case timeout
}
