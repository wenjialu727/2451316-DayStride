import Foundation

/// 复盘建议的类型。
public enum SuggestionKind: String, Codable, Sendable, CaseIterable {
    /// 下调练习强度。
    case reduceIntensity
    /// 维持当前强度。
    case keepSteady
    /// 提升练习强度。
    case increaseIntensity
    /// 调整时段安排。
    case rerouteTimeSlot
    /// 保持连续打卡。
    case maintainStreak
}

/// 一条复盘建议。
public struct ReviewSuggestion: Codable, Sendable, Equatable {
    public let kind: SuggestionKind
    /// nil 表示全局建议。
    public let subject: String?
    /// 中文理由，只引用输入中已存在的事实与数值。
    public let reason: String

    public init(kind: SuggestionKind, subject: String?, reason: String) {
        self.kind = kind
        self.subject = subject
        self.reason = reason
    }
}
