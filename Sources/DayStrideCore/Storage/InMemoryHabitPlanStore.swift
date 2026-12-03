import Foundation

/// 计划存储的内存实现：进程内有效，重启丢失。按日历日键控，线程安全。
public final class InMemoryHabitPlanStore: HabitPlanStore, @unchecked Sendable {
    private let lock = NSLock()
    private var plans: [Date: [HabitUnit]]

    public init() {
        self.plans = [:]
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
    }

    public func plan(forDay day: Date, calendar: Calendar) -> [HabitUnit]? {
        lock.lock()
        defer { lock.unlock() }
        return plans.first { calendar.isDate($0.key, inSameDayAs: day) }?.value
    }
}
