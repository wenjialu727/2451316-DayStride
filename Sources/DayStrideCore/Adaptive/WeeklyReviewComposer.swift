import Foundation

/// 周复盘生成：完全由确定性阈值导出建议，无随机、无模型参与。
public enum WeeklyReviewComposer {
    private static let reduceThreshold = 0.5
    private static let increaseThreshold = 0.8
    private static let manyUnitsThreshold = 3
    private static let streakThreshold = 7

    /// 生成一周复盘。
    ///
    /// 截断顺序：全局建议在前，单科目建议按完成度升序（同值保持输入顺序）。
    public static func compose(
        subjectStats: [SubjectStat],
        streakDays: Int,
        maxSuggestions: Int = 3
    ) -> WeeklyReview {
        guard !subjectStats.isEmpty else {
            return WeeklyReview(headline: "本周还没有可复盘的计划", suggestions: [])
        }

        let distinctSubjectCount = Set(subjectStats.map { $0.subject }).count

        var globalSuggestions: [ReviewSuggestion] = []
        if streakDays >= streakThreshold {
            globalSuggestions.append(
                ReviewSuggestion(
                    kind: .maintainStreak,
                    subject: nil,
                    reason: "已连续打卡 \(streakDays) 天，建议保持当前节奏。"
                )
            )
        }

        let subjectSuggestions = subjectStats.enumerated()
            .sorted { lhs, rhs in
                if lhs.element.completionRate != rhs.element.completionRate {
                    return lhs.element.completionRate < rhs.element.completionRate
                }
                return lhs.offset < rhs.offset
            }
            .map { suggestion(for: $0.element) }

        let limit = max(0, maxSuggestions)
        let combined = (globalSuggestions + subjectSuggestions).prefix(limit)

        return WeeklyReview(
            headline: "本周共涉及 \(distinctSubjectCount) 个科目，以下是复盘建议",
            suggestions: Array(combined)
        )
    }

    /// 单科目阈值判定：<0.5 减强度；[0.5,0.8) 调时段；>=0.8 按计划数升强度或维持。
    private static func suggestion(for stat: SubjectStat) -> ReviewSuggestion {
        let percent = Int((stat.completionRate * 100).rounded())
        if stat.completionRate < reduceThreshold {
            return ReviewSuggestion(
                kind: .reduceIntensity,
                subject: stat.subject,
                reason: "「\(stat.subject)」本周完成度 \(percent)%，低于 50%，建议下调练习强度。"
            )
        }
        if stat.completionRate < increaseThreshold {
            return ReviewSuggestion(
                kind: .rerouteTimeSlot,
                subject: stat.subject,
                reason: "「\(stat.subject)」本周完成度 \(percent)%，建议调整时段安排。"
            )
        }
        if stat.plannedUnitCount >= manyUnitsThreshold {
            return ReviewSuggestion(
                kind: .increaseIntensity,
                subject: stat.subject,
                reason: "「\(stat.subject)」本周完成度 \(percent)%，计划 \(stat.plannedUnitCount) 个单元，建议提升练习强度。"
            )
        }
        return ReviewSuggestion(
            kind: .keepSteady,
            subject: stat.subject,
            reason: "「\(stat.subject)」本周完成度 \(percent)%，计划 \(stat.plannedUnitCount) 个单元，建议维持当前强度。"
        )
    }
}
