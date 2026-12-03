import Foundation

/// 单科目的一周完成情况统计，由调用方按与完成度计算相同的口径给出。
public struct SubjectStat: Codable, Sendable, Equatable {
    public let subject: String
    public let plannedUnitCount: Int
    public let checkedInUnitCount: Int
    /// 完成度，取值 0...1。
    public let completionRate: Double

    public init(
        subject: String,
        plannedUnitCount: Int,
        checkedInUnitCount: Int,
        completionRate: Double
    ) {
        self.subject = subject
        self.plannedUnitCount = plannedUnitCount
        self.checkedInUnitCount = checkedInUnitCount
        self.completionRate = completionRate
    }
}
