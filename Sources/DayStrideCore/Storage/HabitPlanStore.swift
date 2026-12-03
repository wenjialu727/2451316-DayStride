import Foundation

/// 习惯计划存储契约：实现可为内存或持久化，调用方只依赖协议。
public protocol HabitPlanStore: Sendable {
    /// 设置某日计划；同 id 单元自动去重（保留最后出现的一份），同日重复设置直接覆盖。
    func setPlan(_ units: [HabitUnit], forDay day: Date)
    /// 查询某日计划，当日无计划返回 `nil`。
    func plan(forDay day: Date, calendar: Calendar) -> [HabitUnit]?
}

public extension HabitPlanStore {
    /// 默认以 `Calendar.current` 判定日历日。
    func plan(forDay day: Date) -> [HabitUnit]? {
        plan(forDay: day, calendar: .current)
    }
}
