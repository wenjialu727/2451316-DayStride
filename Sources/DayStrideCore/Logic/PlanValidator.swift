import Foundation

/// 计划校验失败的错误类型。
public enum ValidationError: Error, Equatable {
    case emptySubject
    case emptyTimeSlot
    case invalidIntensity
}

/// 计划输入校验：subject 非空（trim 后）、timeSlot 非空、intensity 在 1...3。
public enum PlanValidator {
    /// 校验计划输入，合法则返回构造好的 `HabitUnit`，非法抛出 `ValidationError`。
    ///
    /// - Note: `subject` 仅用于判空时 trim，返回的 `HabitUnit` 保留原始 `subject` 文本。
    public static func validate(
        subject: String,
        timeSlot: String,
        intensity: Int
    ) throws -> HabitUnit {
        let trimmedSubject = subject.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedSubject.isEmpty else { throw ValidationError.emptySubject }
        guard !timeSlot.isEmpty else { throw ValidationError.emptyTimeSlot }
        guard (1...3).contains(intensity) else { throw ValidationError.invalidIntensity }
        return HabitUnit(subject: subject, timeSlot: timeSlot, intensity: intensity)
    }
}
