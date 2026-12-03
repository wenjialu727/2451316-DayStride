import Foundation

/// 当日概览的一行：计划单元与当日打卡的投影。
public struct TodayOverviewItem: Sendable, Equatable {
    public let unit: HabitUnit
    public let checkIn: CheckIn?
    public let photoFilename: String?

    public var isCheckedIn: Bool {
        checkIn != nil
    }

    public init(unit: HabitUnit, checkIn: CheckIn?, photoFilename: String?) {
        self.unit = unit
        self.checkIn = checkIn
        self.photoFilename = photoFilename
    }
}
