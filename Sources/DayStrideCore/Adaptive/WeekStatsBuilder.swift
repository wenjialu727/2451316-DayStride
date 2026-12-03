import Foundation

/// 近 N 天按科目汇总的确定性统计：只读存储，不涉及当前时间与 UI。
public enum WeekStatsBuilder {
    /// 默认统计窗口天数。
    public static let defaultWindowDays = 7

    /// 统计 `endingOn` 所在日历日往前共 `windowDays` 天（含当日）的计划完成情况。
    ///
    /// `completionRate` 用窗口汇总口径（已打卡单元数 / 计划单元总数），不是每日完成度的平均。
    public static func subjectStats(
        plans: any HabitPlanStore,
        checkIns: any CheckInStore,
        endingOn day: Date,
        windowDays: Int = defaultWindowDays,
        calendar: Calendar = .current
    ) -> [SubjectStat] {
        guard windowDays > 0 else { return [] }

        var plannedCounts: [String: Int] = [:]
        var checkedCounts: [String: Int] = [:]

        let endDay = calendar.startOfDay(for: day)
        for offset in 0..<windowDays {
            guard let date = calendar.date(byAdding: .day, value: -offset, to: endDay) else { continue }
            guard let plan = plans.plan(forDay: date, calendar: calendar), !plan.isEmpty else { continue }

            // 同一单元当日重复打卡只算一次；计划外的 habitId 不参与匹配。
            let checkedHabitIds = Set(checkIns.checkIns(onDay: date, calendar: calendar).map { $0.habitId })
            for unit in plan {
                plannedCounts[unit.subject, default: 0] += 1
                if checkedHabitIds.contains(unit.id) {
                    checkedCounts[unit.subject, default: 0] += 1
                }
            }
        }

        return plannedCounts
            .map { element -> SubjectStat in
                let checked = checkedCounts[element.key] ?? 0
                return SubjectStat(
                    subject: element.key,
                    plannedUnitCount: element.value,
                    checkedInUnitCount: checked,
                    completionRate: Double(checked) / Double(element.value)
                )
            }
            .sorted { lhs, rhs in
                if lhs.completionRate != rhs.completionRate {
                    return lhs.completionRate < rhs.completionRate
                }
                return lhs.subject < rhs.subject
            }
    }
}
