import Foundation

/// 历史页的一条记录：已把 habitId 解析成科目名。
public struct CheckInHistoryEntry: Identifiable, Sendable, Equatable {
    public let id: UUID
    public let subject: String
    public let text: String
    public let photoReference: String?
    public let checkedAt: Date
    public let sceneTag: String?
    public let ocrExcerpt: String?

    public init(
        id: UUID,
        subject: String,
        text: String,
        photoReference: String?,
        checkedAt: Date,
        sceneTag: String? = nil,
        ocrExcerpt: String? = nil
    ) {
        self.id = id
        self.subject = subject
        self.text = text
        self.photoReference = photoReference
        self.checkedAt = checkedAt
        self.sceneTag = sceneTag
        self.ocrExcerpt = ocrExcerpt
    }

    /// 给历史页一行小字用：场景与照片文字拼在一起，都没有时返回 nil。
    public var observationSummary: String? {
        switch (sceneTag, ocrExcerpt) {
        case let (tag?, ocr?):
            return "\(tag) · \(ocr)"
        case let (tag?, nil):
            return tag
        case let (nil, ocr?):
            return "照片文字 \(ocr)"
        case (nil, nil):
            return nil
        }
    }
}

/// 历史页的一天：`id` 是当天零点。
public struct CheckInHistoryDay: Identifiable, Sendable, Equatable {
    public let id: Date
    public let entries: [CheckInHistoryEntry]

    public init(id: Date, entries: [CheckInHistoryEntry]) {
        self.id = id
        self.entries = entries
    }
}

/// 打卡历史的纯整理：按天倒序、组内按时间倒序、科目按当天计划回填。
public enum CheckInHistoryBuilder {
    /// 默认最多回溯多少天。
    public static let defaultLimit: Int = 30
    /// 当天计划里找不到对应单元时的科目占位。
    public static let fallbackSubject: String = "已删除的计划"

    /// `plansByDay` 的键必须是 `calendar.startOfDay(for:)` 归一后的日期。
    public static func build(
        checkIns: [CheckIn],
        plansByDay: [Date: [HabitUnit]],
        calendar: Calendar,
        limit: Int = defaultLimit
    ) -> [CheckInHistoryDay] {
        guard limit > 0 else { return [] }

        var groups: [Date: [CheckIn]] = [:]
        for checkIn in checkIns {
            let day = calendar.startOfDay(for: checkIn.date)
            groups[day, default: []].append(checkIn)
        }

        let days = groups.keys.sorted(by: >).prefix(limit)
        return days.map { day in
            let units = plansByDay[day] ?? []
            let entries = (groups[day] ?? [])
                .sorted { $0.date > $1.date }
                .map { checkIn in
                    CheckInHistoryEntry(
                        id: checkIn.id,
                        subject: units.first { $0.id == checkIn.habitId }?.subject ?? fallbackSubject,
                        text: checkIn.text,
                        photoReference: checkIn.photoReference,
                        checkedAt: checkIn.date,
                        sceneTag: checkIn.sceneTag,
                        ocrExcerpt: checkIn.ocrExcerpt
                    )
                }
            return CheckInHistoryDay(id: day, entries: entries)
        }
    }
}
