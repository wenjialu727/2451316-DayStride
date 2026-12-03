import Foundation

/// 默认计划的确定性生成器：按位置配对科目与时段，强度固定 2/2/1，无随机、无时间依赖。
public enum DefaultPlanFactory {
    /// 默认科目，按优先级排列。
    public static let defaultSubjects: [String] = ["数学", "英语", "专业课"]
    /// 默认时段，与科目按位置配对。
    public static let defaultSlots: [String] = ["早晨", "上午", "晚上"]

    /// 单日默认计划的单元上限。
    private static let maxUnitCount = 3

    /// 生成默认计划单元：第 j 个单元取 `subjects[j]` 与 `slots[j]`，强度第 0、1 个为 2，其余为 1。
    ///
    /// - Note: 每个单元都经 `PlanValidator.validate` 构造，不绕过校验。
    public static func units(subjects: [String], slots: [String]) throws -> [HabitUnit] {
        guard !subjects.isEmpty else { throw ValidationError.emptySubject }
        guard !slots.isEmpty else { throw ValidationError.emptyTimeSlot }

        let count = min(min(slots.count, subjects.count), maxUnitCount)
        var result: [HabitUnit] = []
        result.reserveCapacity(count)

        for index in 0..<count {
            let intensity = index == 0 ? 2 : (index == 1 ? 2 : 1)
            let unit = try PlanValidator.validate(
                subject: subjects[index],
                timeSlot: slots[index],
                intensity: intensity
            )
            result.append(unit)
        }
        return result
    }
}
