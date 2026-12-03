import Foundation

/// 计划播种服务：向存储写入从某日起连续七天的默认计划，默认只补空缺、不覆盖。
public struct PlanBootstrapper: Sendable {
    /// 一次播种覆盖的天数。
    public static let defaultDayCount = 7

    private let plans: any HabitPlanStore
    private let calendar: Calendar

    public init(plans: any HabitPlanStore, calendar: Calendar = .current) {
        self.plans = plans
        self.calendar = calendar
    }

    /// 从 `start` 所在日历日起连续七天写入默认计划，返回实际写入的天数。
    ///
    /// `overwrite` 为 false 时跳过已有非空计划的日期；生成单元失败时一天都不写并返回 0，不抛出。
    public func bootstrap(
        from start: Date,
        overwrite: Bool = false,
        subjects: [String] = DefaultPlanFactory.defaultSubjects,
        slots: [String] = DefaultPlanFactory.defaultSlots
    ) -> Int {
        // 先整体生成，失败即整体放弃，避免写入半周脏计划。
        guard let units = try? DefaultPlanFactory.units(subjects: subjects, slots: slots) else {
            return 0
        }

        let firstDay = calendar.startOfDay(for: start)
        var written = 0

        for offset in 0..<Self.defaultDayCount {
            guard let day = calendar.date(byAdding: .day, value: offset, to: firstDay) else { continue }
            if !overwrite, let existing = plans.plan(forDay: day, calendar: calendar), !existing.isEmpty {
                continue
            }
            plans.setPlan(units, forDay: day)
            written += 1
        }
        return written
    }
}
