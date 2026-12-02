import Foundation

/// 习惯单元：计划的最小组成，由科目 / 时段 / 强度构成的可执行项。
public struct HabitUnit: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let subject: String
    public let timeSlot: String
    public let intensity: Int

    public init(id: UUID = UUID(), subject: String, timeSlot: String, intensity: Int) {
        self.id = id
        self.subject = subject
        self.timeSlot = timeSlot
        self.intensity = intensity
    }

    /// 身份以 id 为准：同一 id 的两个实例视为同一个习惯单元。
    public static func == (lhs: HabitUnit, rhs: HabitUnit) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
