import Foundation

/// 端侧分类标识符到中文提示的纯映射：不依赖任何平台框架。
public enum SceneTagMapper {
    /// 低于该置信度的结果一律视为识别不出。
    public static let minimumConfidence: Double = 0.2
    /// 无法归类时使用的标签。
    public static let unknownTag = "其他场景"

    /// 学习场景关键词；顺序有意义，`notebook` 必须排在 `book` 之前。
    public static let studyKeywords: [String] = [
        "notebook", "document", "paper", "stationery", "library",
        "bookcase", "bookshelf", "book", "computer", "keyboard", "desk"
    ]
    /// 饮食场景关键词。
    public static let foodKeywords: [String] = [
        "food", "dish", "plate", "meal", "bread", "fruit", "cafe", "coffee", "cup"
    ]
    /// 户外场景关键词。
    public static let outdoorKeywords: [String] = [
        "outdoor", "park", "street", "sky", "tree", "grass", "garden", "beach", "mountain"
    ]

    /// 把分类器输出折算成中文提示；低置信度或空标识符走兜底文案。
    public static func insight(identifier: String, confidence: Double) -> SceneInsight {
        let normalized = identifier.lowercased()

        guard !normalized.isEmpty, confidence >= minimumConfidence else {
            return SceneInsight(
                tag: unknownTag,
                category: .other,
                headline: "识别不出明确场景，照片照样能当打卡证据"
            )
        }

        if let keyword = studyKeywords.first(where: { normalized.contains($0) }) {
            let tag = studyTag(for: keyword)
            return SceneInsight(tag: tag, category: .study, headline: "识别为：\(tag)（学习场景）")
        }

        if let keyword = foodKeywords.first(where: { normalized.contains($0) }) {
            let drinkKeywords: Set<String> = ["cafe", "coffee", "cup"]
            let tag = drinkKeywords.contains(keyword) ? "饮品与咖啡" : "饮食"
            return SceneInsight(tag: tag, category: .food, headline: "识别为：\(tag)（饮食场景）")
        }

        if outdoorKeywords.contains(where: { normalized.contains($0) }) {
            return SceneInsight(tag: "户外", category: .outdoor, headline: "识别为：户外（户外场景）")
        }

        return SceneInsight(tag: unknownTag, category: .other, headline: "识别为：其他场景")
    }

    private static func studyTag(for keyword: String) -> String {
        switch keyword {
        case "notebook", "document", "paper", "stationery":
            return "笔记与资料"
        case "library":
            return "图书馆"
        case "bookcase", "bookshelf", "book":
            return "书架"
        case "computer", "keyboard", "desk":
            return "书桌与电脑"
        default:
            return "学习场景"
        }
    }
}
