import Foundation

/// 打卡存储的内存实现：进程内有效，重启丢失。线程安全（NSLock 保护）。
public final class InMemoryCheckInStore: CheckInStore, @unchecked Sendable {
    private let lock = NSLock()
    private var storage: [CheckIn]

    public init(seed: [CheckIn] = []) {
        self.storage = seed
    }

    public func append(_ checkIn: CheckIn) throws {
        lock.lock()
        defer { lock.unlock() }
        guard !storage.contains(where: { $0.id == checkIn.id }) else {
            throw StoreError.duplicateId
        }
        storage.append(checkIn)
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
