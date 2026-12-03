import Foundation

/// 最近活动类型：与平台无关的枚举，Core 侧不感知平台传感器框架。
public enum MotionActivityKind: String, Sendable, CaseIterable {
    case stationary
    case walking
    case running
    case cycling
    case automotive
    case unknown

    /// 中文展示名。
    public var label: String {
        switch self {
        case .stationary:
            return "静坐"
        case .walking:
            return "步行"
        case .running:
            return "跑步"
        case .cycling:
            return "骑行"
        case .automotive:
            return "乘车"
        case .unknown:
            return "活动"
        }
    }
}

/// 一次运动数据快照：截至采集时刻的今日步数与最近活动类型。
public struct MotionSnapshot: Sendable, Equatable {
    public let steps: Int
    public let activity: MotionActivityKind?
    public let capturedAt: Date

    public init(steps: Int, activity: MotionActivityKind?, capturedAt: Date) {
        self.steps = steps
        self.activity = activity
        self.capturedAt = capturedAt
    }
}
