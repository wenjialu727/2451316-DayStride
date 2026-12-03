import Foundation

/// 照片存储错误类型。
public enum PhotoStoreError: Error, Equatable, Sendable {
    /// 文件或记录不存在。
    case notFound
    /// 数据为空。
    case emptyData
    /// 文件读写失败。
    case ioFailure
}
