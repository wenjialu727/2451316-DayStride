import Foundation

/// 一张打卡照片的元数据记录；只存文件名，二进制由 `PhotoStore` 管理。
public struct PhotoRecord: Codable, Sendable, Equatable, Identifiable {
    public let id: UUID
    /// 形如 20261203-101500-a1b2c3d4.jpg。
    public let filename: String
    public let createdAt: Date
    public let byteSize: Int
    /// SHA-256 十六进制小写，64 字符。
    public let contentHash: String

    public init(
        id: UUID = UUID(),
        filename: String,
        createdAt: Date,
        byteSize: Int,
        contentHash: String
    ) {
        self.id = id
        self.filename = filename
        self.createdAt = createdAt
        self.byteSize = byteSize
        self.contentHash = contentHash
    }
}
