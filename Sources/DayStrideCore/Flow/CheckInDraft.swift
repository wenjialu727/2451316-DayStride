import Foundation

/// 一次打卡请求的输入。
public struct CheckInDraft: Sendable, Equatable {
    public let habitId: UUID
    public let date: Date
    public let text: String
    public let photoData: Data?
    public let category: String?

    public init(
        habitId: UUID,
        date: Date,
        text: String,
        photoData: Data? = nil,
        category: String? = nil
    ) {
        self.habitId = habitId
        self.date = date
        self.text = text
        self.photoData = photoData
        self.category = category
    }
}
