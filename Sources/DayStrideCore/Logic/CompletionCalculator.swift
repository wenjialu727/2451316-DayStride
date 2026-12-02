import Foundation

/// 完成度计算纯逻辑：按日历日归属，不依赖 UI 与持久化，可在 CI 脱离模拟器验证。
public enum CompletionCalculator {
    /// 计算指定日历日的完成度。
    ///
    /// 口径：当日已打卡且属于计划的习惯单元数 / 当日计划单元数。
    /// 同一单元当日重复打卡只计一次；不属于计划的打卡不计入；无计划返回 nil。
    ///
    /// - Parameters:
    ///   - day: 待评估的日期（取其所在日历日）。
    ///   - plannedUnits: 当日计划的习惯单元。
    ///   - checkIns: 全部打卡记录（会按日历日与计划归属过滤）。
    ///   - calendar: 用于判定日历日归属的日历，默认 `Calendar.current`。
    /// - Returns: 完成度，区间 0...1；当日无计划返回 `nil`。
    public static func completionRate(
        forDay day: Date,
        plannedUnits: [HabitUnit],
        checkIns: [CheckIn],
        calendar: Calendar = .current
    ) -> Double? {
        let plannedIds = Set(plannedUnits.map { $0.id })
        guard !plannedIds.isEmpty else { return nil }

        let checkedInIds = Set(
            checkIns
                .filter { calendar.isDate($0.date, inSameDayAs: day) && plannedIds.contains($0.habitId) }
                .map { $0.habitId }
        )

        return Double(checkedInIds.count) / Double(plannedIds.count)
    }
}
