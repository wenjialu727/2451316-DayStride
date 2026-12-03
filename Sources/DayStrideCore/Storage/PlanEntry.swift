import Foundation

/// 单日计划条目：落盘结构与运行态共用，日期与单元一一对应。
public struct PlanEntry: Codable, Sendable, Equatable {
    public let date: Date
    public let units: [HabitUnit]

    public init(date: Date, units: [HabitUnit]) {
        self.date = date
        self.units = units
    }
}
