import Foundation

/// 场景大类：只用于展示分组，不参与识别本身。
public enum SceneCategory: String, Sendable, CaseIterable {
    case study
    case food
    case outdoor
    case other
}

/// 一次端侧识别的结果：标签、场景大类与中文提示文案。
public struct SceneInsight: Sendable, Equatable {
    public let tag: String
    public let category: SceneCategory
    public let headline: String

    public init(tag: String, category: SceneCategory, headline: String) {
        self.tag = tag
        self.category = category
        self.headline = headline
    }
}
