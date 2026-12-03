import Foundation

/// 打卡存储的 JSON 文件实现：以 Codable 数组全量覆写落盘，线程安全。
public final class JSONFileCheckInStore: CheckInStore, @unchecked Sendable {
    private let lock = NSLock()
    private let fileURL: URL
    private var storage: [CheckIn]

    /// 从指定文件 URL 加载；文件不存在视为空，JSON 损坏抛 `StoreError.corruptFile`。
    public init(fileURL: URL) throws {
        self.fileURL = fileURL
        if FileManager.default.fileExists(atPath: fileURL.path) {
            guard let data = FileManager.default.contents(atPath: fileURL.path) else {
                throw StoreError.corruptFile
            }
            do {
                self.storage = try JSONDecoder().decode([CheckIn].self, from: data)
            } catch {
                throw StoreError.corruptFile
            }
        } else {
            self.storage = []
        }
    }

    private func persistLocked() throws {
        do {
            let data = try JSONEncoder().encode(storage)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw StoreError.ioFailure
        }
    }

    public func append(_ checkIn: CheckIn) throws {
        lock.lock()
        defer { lock.unlock() }
        guard !storage.contains(where: { $0.id == checkIn.id }) else {
            throw StoreError.duplicateId
        }
        storage.append(checkIn)
        try persistLocked()
    }

    public func checkIns(onDay day: Date, calendar: Calendar) -> [CheckIn] {
        lock.lock()
        defer { lock.unlock() }
        return storage.filter { calendar.isDate($0.date, inSameDayAs: day) }
    }

    public func allCheckIns() -> [CheckIn] {
        lock.lock()
        defer { lock.unlock() }
        return storage
    }
}
