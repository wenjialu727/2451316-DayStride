import Foundation

/// 每日打卡：用户对当日执行情况的记录（文字 + 可选照片引用 / 分类）。
public struct CheckIn: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let habitId: UUID
    public let date: Date
    public let text: String
    public let photoReference: String?
    public let category: String?

    public init(
        id: UUID = UUID(),
        habitId: UUID,
        date: Date,
        text: String,
        photoReference: String? = nil,
        category: String? = nil
    ) {
        self.id = id
        self.habitId = habitId
        self.date = date
        self.text = text
        self.photoReference = photoReference
        self.category = category
    }

    /// 身份以 id 为准：同一 id 的两条打卡视为同一条记录。
    public static func == (lhs: CheckIn, rhs: CheckIn) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
