import Foundation

/// 一次打卡请求的输入。
public struct CheckInDraft: Sendable, Equatable {
    public let habitId: UUID
    public let date: Date
    public let text: String
    public let photoData: Data?
    public let category: String?
    public let sceneTag: String?
    public let ocrExcerpt: String?

    public init(
        habitId: UUID,
        date: Date,
        text: String,
        photoData: Data? = nil,
        category: String? = nil,
        sceneTag: String? = nil,
        ocrExcerpt: String? = nil
    ) {
        self.habitId = habitId
        self.date = date
        self.text = text
        self.photoData = photoData
        self.category = category
        self.sceneTag = sceneTag
        self.ocrExcerpt = ocrExcerpt
    }
}
