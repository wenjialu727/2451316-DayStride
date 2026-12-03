import Foundation

/// 计划自适应：只调整 intensity（每次 ±1，夹在 1...3），保持单元身份与顺序不变。
public enum PlanAdjuster {
    private static let reduceThreshold = 0.5
    private static let increaseThreshold = 0.8
    private static let manyUnitsThreshold = 3

    public static func adjust(plan: [HabitUnit], stats: [SubjectStat]) -> [HabitUnit] {
        plan.map { unit in
            guard let stat = stats.first(where: { $0.subject == unit.subject }) else {
                return unit
            }
            let newIntensity: Int
            if stat.completionRate < reduceThreshold {
                newIntensity = max(1, unit.intensity - 1)
            } else if stat.completionRate >= increaseThreshold, stat.plannedUnitCount >= manyUnitsThreshold {
                newIntensity = min(3, unit.intensity + 1)
            } else {
                newIntensity = unit.intensity
            }
            guard newIntensity != unit.intensity else { return unit }
            return HabitUnit(
                id: unit.id,
                subject: unit.subject,
                timeSlot: unit.timeSlot,
                intensity: newIntensity
            )
        }
    }
}
