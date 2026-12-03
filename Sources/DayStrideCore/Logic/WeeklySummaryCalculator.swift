import Foundation

/// 一周的完成度汇总结果。
public struct WeeklySummary: Codable, Sendable, Equatable {
    public let weekStart: Date
    public let dayCount: Int
    /// 逐日完成度，索引 0 对应 `weekStart`；无计划日为 `nil`。
    public let dailyCompletionRates: [Double?]
    /// 周内有计划（且非空）的日数。
    public let plannedDayCount: Int
    /// 周内各计划日「属于计划且当日有打卡的去重 habitId 数」之和。
    public let totalCheckedInUnitCount: Int

    public init(
        weekStart: Date,
        dayCount: Int,
        dailyCompletionRates: [Double?],
        plannedDayCount: Int,
        totalCheckedInUnitCount: Int
    ) {
        self.weekStart = weekStart
        self.dayCount = dayCount
        self.dailyCompletionRates = dailyCompletionRates
        self.plannedDayCount = plannedDayCount
        self.totalCheckedInUnitCount = totalCheckedInUnitCount
    }
}

/// 周汇总计算：逐日复用 `CompletionCalculator`，并汇总有计划日数与已打卡单元合计。
public enum WeeklySummaryCalculator {
    /// - Parameters:
    ///   - weekStart: 周起始日期（取其所在日历日为第 0 天）。
    ///   - plansByDay: 各日计划，键为该日内任意时刻（按日历日匹配）。
    ///   - checkIns: 全部打卡记录。
    ///   - calendar: 判定日历日归属的日历，默认 `.current`。
    ///   - dayCount: 周跨度天数，默认 7。
    public static func summarize(
        weekStart: Date,
        plansByDay: [Date: [HabitUnit]],
        checkIns: [CheckIn],
        calendar: Calendar = .current,
        dayCount: Int = 7
    ) -> WeeklySummary {
        var rates: [Double?] = []
        var plannedDayCount = 0
        var totalCheckedIn = 0

        for offset in 0..<dayCount {
            guard let day = calendar.date(byAdding: .day, value: offset, to: weekStart) else {
                rates.append(nil)
                continue
            }
            let planned = plansByDay.first { calendar.isDate($0.key, inSameDayAs: day) }?.value
            if let planned = planned, !planned.isEmpty {
                plannedDayCount += 1
                let rate = CompletionCalculator.completionRate(
                    forDay: day,
                    plannedUnits: planned,
                    checkIns: checkIns,
                    calendar: calendar
                )
                rates.append(rate)
                let plannedIds = Set(planned.map { $0.id })
                let checkedIds = Set(
                    checkIns
                        .filter { calendar.isDate($0.date, inSameDayAs: day) && plannedIds.contains($0.habitId) }
                        .map { $0.habitId }
                )
                totalCheckedIn += checkedIds.count
            } else {
                rates.append(nil)
            }
        }

        return WeeklySummary(
            weekStart: weekStart,
            dayCount: dayCount,
            dailyCompletionRates: rates,
            plannedDayCount: plannedDayCount,
            totalCheckedInUnitCount: totalCheckedIn
        )
    }
}
