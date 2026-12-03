import Foundation

/// 计划编辑的纯规则：科目清洗、强度夹取、单元增删。不做 IO、不碰日历。
public enum PlanEditing {
    /// 科目最长字数（按字符计）。
    public static let maxSubjectLength: Int = 12
    /// 时段最长字数。
    public static let maxTimeSlotLength: Int = 8
    /// 新单元的默认强度。
    public static let defaultIntensity: Int = 30
    /// 强度允许范围（分钟）。
    public static let intensityRange: ClosedRange<Int> = 10...180
    /// 时段留空时使用的占位文案。
    public static let defaultTimeSlot: String = "今天"

    /// 去首尾空白后仍非空才返回，超长截断到 `maxSubjectLength`。
    public static func sanitizedSubject(_ raw: String) -> String? {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        return String(trimmed.prefix(maxSubjectLength))
    }

    /// 时段清洗：空输入回落到 `defaultTimeSlot`，超长截断。
    public static func sanitizedTimeSlot(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return defaultTimeSlot }
        return String(trimmed.prefix(maxTimeSlotLength))
    }

    /// 强度夹取到 `intensityRange`。
    public static func clampedIntensity(_ raw: Int) -> Int {
        min(max(raw, intensityRange.lowerBound), intensityRange.upperBound)
    }

    /// 同 id 覆盖原位，否则追加到末尾。
    public static func upserting(_ unit: HabitUnit, into units: [HabitUnit]) -> [HabitUnit] {
        var result = units
        if let index = result.firstIndex(where: { $0.id == unit.id }) {
            result[index] = unit
        } else {
            result.append(unit)
        }
        return result
    }

    /// 按 id 移除；不存在时原样返回。
    public static func removing(id: UUID, from units: [HabitUnit]) -> [HabitUnit] {
        units.filter { $0.id != id }
    }
}
