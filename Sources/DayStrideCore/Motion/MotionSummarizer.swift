import Foundation

/// 运动摘要：由快照导出的档位文案与是否鼓励打卡。
public struct MotionSummary: Sendable, Equatable {
    public let steps: Int
    public let activity: MotionActivityKind?
    public let headline: String
    public let encouragesCheckIn: Bool

    public init(
        steps: Int,
        activity: MotionActivityKind?,
        headline: String,
        encouragesCheckIn: Bool
    ) {
        self.steps = steps
        self.activity = activity
        self.headline = headline
        self.encouragesCheckIn = encouragesCheckIn
    }
}

/// 运动汇总：纯函数，只依据步数与活动类型给出确定文案。
public enum MotionSummarizer {
    /// 每日步数目标。
    public static let dailyStepGoal = 6000
    /// 鼓励打卡的步数门槛。
    public static let encourageThreshold = 3000

    /// 把快照折算成摘要；负步数按 0 处理。
    public static func summarize(_ snapshot: MotionSnapshot) -> MotionSummary {
        let steps = max(0, snapshot.steps)

        let headline: String
        if steps >= dailyStepGoal {
            headline = "今天已走 \(steps) 步，活动量达标"
        } else if steps >= encourageThreshold {
            headline = "今天已走 \(steps) 步，再走一走就达标"
        } else {
            headline = "今天只走了 \(steps) 步，起来动一动"
        }

        let activeKinds: Set<MotionActivityKind> = [.walking, .running, .cycling]
        let hasActiveMotion = snapshot.activity.map { activeKinds.contains($0) } ?? false

        return MotionSummary(
            steps: steps,
            activity: snapshot.activity,
            headline: headline,
            encouragesCheckIn: hasActiveMotion || steps >= encourageThreshold
        )
    }
}
