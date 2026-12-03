import Foundation

/// 连续打卡天数计算：从终点日（含当日）往回数连续「有至少一条打卡」的日历日。
public enum StreakCalculator {
    /// - Parameters:
    ///   - endDate: 终点日期（含当日）。当日无打卡时从其前一天开始数（当日未到 24 点不算断档）。
    ///   - checkIns: 全部打卡记录。
    ///   - calendar: 判定日历日归属的日历，默认 `.current`。
    /// - Returns: 连续打卡天数；无任何打卡返回 0。
    public static func streak(
        endingOn endDate: Date,
        checkIns: [CheckIn],
        calendar: Calendar = .current
    ) -> Int {
        let checkedDays = Set(checkIns.map { calendar.startOfDay(for: $0.date) })
        guard !checkedDays.isEmpty else { return 0 }

        var cursor = endDate
        if !checkedDays.contains(calendar.startOfDay(for: cursor)) {
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { return 0 }
            cursor = previous
        }

        var count = 0
        while checkedDays.contains(calendar.startOfDay(for: cursor)) {
            count += 1
            guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
            cursor = previous
        }
        return count
    }
}
