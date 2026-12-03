import Foundation

/// 一周复盘结果：标题与建议列表。
public struct WeeklyReview: Codable, Sendable, Equatable {
    public let headline: String
    public let suggestions: [ReviewSuggestion]

    public init(headline: String, suggestions: [ReviewSuggestion]) {
        self.headline = headline
        self.suggestions = suggestions
    }
}
