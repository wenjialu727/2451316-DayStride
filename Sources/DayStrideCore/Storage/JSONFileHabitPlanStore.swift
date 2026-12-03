import Foundation

/// 计划存储的 JSON 文件实现：以 `[PlanEntry]` 全量覆写落盘，线程安全，兼容旧字典格式。
public final class JSONFileHabitPlanStore: HabitPlanStore, @unchecked Sendable {
    private let lock = NSLock()
    private let fileURL: URL
    private var entries: [PlanEntry]

    /// 从指定文件 URL 加载；文件不存在视为空，JSON 损坏抛 `StoreError.corruptFile`。
    public init(fileURL: URL) throws {
        self.fileURL = fileURL
        if FileManager.default.fileExists(atPath: fileURL.path) {
            guard let data = FileManager.default.contents(atPath: fileURL.path),
                  let decoded = Self.decodeEntries(from: data) else {
                throw StoreError.corruptFile
            }
            self.entries = decoded
        } else {
            self.entries = []
        }
    }

    /// 先按新格式解码，失败再兼容旧的 `[Date: [HabitUnit]]` 字典并摊平；两种都失败返回 nil。
    private static func decodeEntries(from data: Data) -> [PlanEntry]? {
        let decoder = JSONDecoder()
        if let entries = try? decoder.decode([PlanEntry].self, from: data) {
            return entries
        }
        guard let legacy = try? decoder.decode([Date: [HabitUnit]].self, from: data) else {
            return nil
        }
        return legacy
            .map { PlanEntry(date: $0.key, units: $0.value) }
            .sorted { $0.date < $1.date }
    }

    private func persistLocked() throws {
        do {
            let data = try JSONEncoder().encode(entries)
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
        setPlan(units, forDay: day, calendar: .current)
    }

    /// 键由调用方传入的 `calendar` 归一；同日条目原位替换，保证写入顺序稳定。
    public func setPlan(_ units: [HabitUnit], forDay day: Date, calendar: Calendar) {
        lock.lock()
        defer { lock.unlock() }
        let key = calendar.startOfDay(for: day)
        let normalized = deduplicated(units)
        if let index = entries.firstIndex(where: { calendar.isDate($0.date, inSameDayAs: key) }) {
            entries[index] = PlanEntry(date: key, units: normalized)
        } else {
            entries.append(PlanEntry(date: key, units: normalized))
        }
        try? persistLocked()
    }

    public func plan(forDay day: Date, calendar: Calendar) -> [HabitUnit]? {
        lock.lock()
        defer { lock.unlock() }
        return entries.first { calendar.isDate($0.date, inSameDayAs: day) }?.units
    }
}
