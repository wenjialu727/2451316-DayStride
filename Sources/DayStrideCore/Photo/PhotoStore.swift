import Foundation

/// 照片存储契约：以文件名为键管理照片二进制，记录只保存元数据。
public protocol PhotoStore: Sendable {
    /// 保存照片；内容相同（SHA-256 一致）时复用既有记录，不写第二份文件。
    func save(data: Data, createdAt: Date) throws -> PhotoRecord
    /// 按文件名读取照片字节；不存在时抛 `PhotoStoreError.notFound`。
    func load(filename: String) throws -> Data
    /// 全部记录，按 createdAt 升序（同时间按文件名升序）。
    func allRecords() -> [PhotoRecord]
    /// 删除照片文件与记录；文件不存在时抛 `PhotoStoreError.notFound`。
    func delete(filename: String) throws
}
