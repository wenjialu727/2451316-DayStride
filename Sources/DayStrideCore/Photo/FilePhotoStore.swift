import CryptoKit
import Foundation

/// 基于文件系统的照片存储：内容哈希去重、固定时区文件名、启动扫描重建记录。
public final class FilePhotoStore: PhotoStore, @unchecked Sendable {
    private let lock = NSLock()
    private let directory: URL
    private var records: [String: PhotoRecord]

    /// 目录不存在则创建；已存在则扫描其中的 .jpg 重建记录。
    public init(directory: URL) throws {
        self.directory = directory
        let fileManager = FileManager.default
        do {
            try fileManager.createDirectory(at: directory, withIntermediateDirectories: true)
        } catch {
            throw PhotoStoreError.ioFailure
        }
        self.records = Self.scanRecords(in: directory)
    }

    // MARK: - 公开同步接口（锁只在同步方法内使用）

    public func save(data: Data, createdAt: Date) throws -> PhotoRecord {
        guard !data.isEmpty else { throw PhotoStoreError.emptyData }
        lock.lock()
        defer { lock.unlock() }

        let hash = Self.sha256Hex(data)
        if let existing = records.values.first(where: { $0.contentHash == hash }) {
            return existing
        }

        let filename = Self.makeFilename(for: createdAt, hash: hash)
        let fileURL = directory.appendingPathComponent(filename)
        do {
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw PhotoStoreError.ioFailure
        }

        let record = PhotoRecord(
            filename: filename,
            createdAt: createdAt,
            byteSize: data.count,
            contentHash: hash
        )
        records[filename] = record
        return record
    }

    public func load(filename: String) throws -> Data {
        lock.lock()
        defer { lock.unlock() }
        let fileURL = directory.appendingPathComponent(filename)
        guard let data = FileManager.default.contents(atPath: fileURL.path) else {
            throw PhotoStoreError.notFound
        }
        return data
    }

    public func allRecords() -> [PhotoRecord] {
        lock.lock()
        defer { lock.unlock() }
        return records.values.sorted { lhs, rhs in
            if lhs.createdAt != rhs.createdAt {
                return lhs.createdAt < rhs.createdAt
            }
            return lhs.filename < rhs.filename
        }
    }

    public func delete(filename: String) throws {
        lock.lock()
        defer { lock.unlock() }
        let fileURL = directory.appendingPathComponent(filename)
        guard FileManager.default.fileExists(atPath: fileURL.path) else {
            throw PhotoStoreError.notFound
        }
        do {
            try FileManager.default.removeItem(at: fileURL)
        } catch {
            throw PhotoStoreError.ioFailure
        }
        records[filename] = nil
    }

    // MARK: - 私有工具

    private static func scanRecords(in directory: URL) -> [String: PhotoRecord] {
        let fileManager = FileManager.default
        let names = (try? fileManager.contentsOfDirectory(atPath: directory.path)) ?? []
        var scanned: [String: PhotoRecord] = [:]
        for name in names where name.lowercased().hasSuffix(".jpg") {
            let fileURL = directory.appendingPathComponent(name)
            guard let data = fileManager.contents(atPath: fileURL.path), !data.isEmpty else {
                continue
            }
            let attributes = try? fileManager.attributesOfItem(atPath: fileURL.path)
            let createdAt = (attributes?[.creationDate] as? Date) ?? Date()
            scanned[name] = PhotoRecord(
                filename: name,
                createdAt: createdAt,
                byteSize: data.count,
                contentHash: sha256Hex(data)
            )
        }
        return scanned
    }

    private static func sha256Hex(_ data: Data) -> String {
        let digest = SHA256.hash(data: data)
        return digest.map { String(format: "%02x", $0) }.joined()
    }

    private static func makeFilename(for createdAt: Date, hash: String) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.calendar = Calendar(identifier: .gregorian)
        formatter.timeZone = TimeZone(identifier: "Asia/Shanghai")
        formatter.dateFormat = "yyyyMMdd-HHmmss"
        return formatter.string(from: createdAt) + "-" + String(hash.prefix(8)) + ".jpg"
    }
}
