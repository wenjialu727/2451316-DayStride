import Foundation

/// 存储层错误类型。
public enum StoreError: Error, Equatable, Sendable {
    /// 追加时 id 已存在。
    case duplicateId
    /// 持久化文件的 JSON 无法解析。
    case corruptFile
    /// 文件读写失败。
    case ioFailure
}
