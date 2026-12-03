import Foundation

/// 把识别行拼成一句可展示的摘录：纯函数，不做 IO。
public enum TextExcerptBuilder {
    /// 最多取几行。
    public static let maxLines: Int = 2
    /// 摘录总字数上限（按字符数，不是字节）。
    public static let maxCharacters: Int = 40

    /// 过滤空白行、按置信度从高到低取前 `maxLines` 行、用顿号连接，超长截断并加省略号。
    public static func excerpt(from lines: [RecognizedLine]) -> String? {
        let cleaned = lines
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard !cleaned.isEmpty else { return nil }

        let sorted = lines
            .filter { !$0.text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
            .sorted { $0.confidence > $1.confidence }
            .prefix(maxLines)
            .map { $0.text.trimmingCharacters(in: .whitespacesAndNewlines) }

        let joined = sorted.joined(separator: "、")
        guard joined.count > maxCharacters else { return joined }
        return String(joined.prefix(maxCharacters)) + "…"
    }
}
