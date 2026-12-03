import Foundation

/// 每日打卡：用户对当日执行情况的记录（文字 + 可选照片引用 / 分类）。
public struct CheckIn: Codable, Sendable, Hashable, Identifiable {
    public let id: UUID
    public let habitId: UUID
    public let date: Date
    public let text: String
    public let photoReference: String?
    public let category: String?
    /// 打卡时的端侧场景标签，例如「学习场景」；未识别为 nil。
    public let sceneTag: String?
    /// 照片文字摘录；未识别或未拍照为 nil。
    public let ocrExcerpt: String?

    public init(
        id: UUID = UUID(),
        habitId: UUID,
        date: Date,
        text: String,
        photoReference: String? = nil,
        category: String? = nil,
        sceneTag: String? = nil,
        ocrExcerpt: String? = nil
    ) {
        self.id = id
        self.habitId = habitId
        self.date = date
        self.text = text
        self.photoReference = photoReference
        self.category = category
        self.sceneTag = sceneTag
        self.ocrExcerpt = ocrExcerpt
    }

    /// 身份以 id 为准：同一 id 的两条打卡视为同一条记录。
    public static func == (lhs: CheckIn, rhs: CheckIn) -> Bool {
        lhs.id == rhs.id
    }

    public func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
}
