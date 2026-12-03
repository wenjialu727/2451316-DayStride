import Foundation

/// 计划存储的 JSON 文件实现：以 Codable 字典全量覆写落盘，线程安全。
public final class JSONFileHabitPlanStore: HabitPlanStore, @unchecked Sendable {
    private let lock = NSLock()
    private let fileURL: URL
    private var plans: [Date: [HabitUnit]]

    /// 从指定文件 URL 加载；文件不存在视为空，JSON 损坏抛 `StoreError.corruptFile`。
    public init(fileURL: URL) throws {
        self.fileURL = fileURL
        if FileManager.default.fileExists(atPath: fileURL.path) {
            guard let data = FileManager.default.contents(atPath: fileURL.path) else {
                throw StoreError.corruptFile
            }
            do {
                self.plans = try JSONDecoder().decode([Date: [HabitUnit]].self, from: data)
            } catch {
                throw StoreError.corruptFile
            }
        } else {
            self.plans = [:]
        }
    }

    private func persistLocked() throws {
        do {
            let data = try JSONEncoder().encode(plans)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            throw StoreError.ioFailure
        }
    }

    /// 按 id 去重，保留最后出现的一份，维持其余相对顺序。
    private func deduplicated(_ units: [HabitUnit]) -> [HabitUnit] {
        var seen: Set<UUID> = []
        var result: [HabitUnit] = []
        for unit in units {
            if seen.contains(unit.id) {
                result.removeAll { $0.id == unit.id }
            }
            seen.insert(unit.id)
            result.append(unit)
        }
        return result
    }

    public func setPlan(_ units: [HabitUnit], forDay day: Date) {
        lock.lock()
        defer { lock.unlock() }
        let key = Calendar.current.startOfDay(for: day)
        plans[key] = deduplicated(units)
        try? persistLocked()
    }

    public func plan(forDay day: Date, calendar: Calendar) -> [HabitUnit]? {
        lock.lock()
        defer { lock.unlock() }
        return plans.first { calendar.isDate($0.key, inSameDayAs: day) }?.value
    }
}
