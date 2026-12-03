import Foundation

/// 陪伴对话的上下文：由调用方从计划、打卡与统计中汇总，供各层 provider 使用。
public struct CompanionContext: Codable, Sendable, Equatable {
    /// 当日完成度；当日无计划为 nil。
    public let todayCompletionRate: Double?
    /// 截至当日的连续打卡天数。
    public let streakDays: Int
    /// 当日计划单元数。
    public let plannedUnitCount: Int
    /// 当日已打卡单元数。
    public let checkedInUnitCount: Int
    /// 最近有打卡的科目，最多 5 个（由调用方截断）。
    public let recentSubjects: [String]

    public init(
        todayCompletionRate: Double?,
        streakDays: Int,
        plannedUnitCount: Int,
        checkedInUnitCount: Int,
        recentSubjects: [String]
    ) {
        self.todayCompletionRate = todayCompletionRate
        self.streakDays = streakDays
        self.plannedUnitCount = plannedUnitCount
        self.checkedInUnitCount = checkedInUnitCount
        self.recentSubjects = recentSubjects
    }
}
