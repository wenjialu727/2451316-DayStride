import CoreMotion
import DayStrideCore
import Foundation

/// CoreMotion 运动数据实现：今日步数与最近一小时活动类型各做一次独立查询。
public final class CoreMotionProvider: MotionProviding, @unchecked Sendable {
    private let pedometer = CMPedometer()
    private let activityManager = CMMotionActivityManager()
    private let calendar: Calendar

    public init(calendar: Calendar = Calendar(identifier: .gregorian)) {
        self.calendar = calendar
    }

    public func todaySnapshot() async -> MotionSnapshot? {
        let now = Date()
        let startOfDay = calendar.startOfDay(for: now)
        let activityStart = now.addingTimeInterval(-3600)

        let steps = await stepsSince(startOfDay, to: now)
        let activity = await latestActivity(since: activityStart, to: now)

        guard steps != nil || activity != nil else { return nil }
        return MotionSnapshot(steps: steps ?? 0, activity: activity, capturedAt: now)
    }

    /// 计步查询：设备不支持计步时返回 nil。
    private func stepsSince(_ start: Date, to end: Date) async -> Int? {
        guard CMPedometer.isStepCountingAvailable() else { return nil }
        return await withCheckedContinuation { continuation in
            pedometer.queryPedometerData(from: start, to: end) { data, _ in
                continuation.resume(returning: data?.numberOfSteps.intValue)
            }
        }
    }

    /// 活动查询：取窗口内最后一条记录的类型；设备不支持时返回 nil。
    private func latestActivity(since start: Date, to end: Date) async -> MotionActivityKind? {
        guard CMMotionActivityManager.isActivityAvailable() else { return nil }
        return await withCheckedContinuation { continuation in
            activityManager.queryActivityStarting(from: start, to: end, to: .main) { activities, _ in
                guard let latest = activities?.last else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(returning: Self.kind(from: latest))
            }
        }
    }

    private static func kind(from activity: CMMotionActivity) -> MotionActivityKind {
        if activity.running {
            return .running
        }
        if activity.cycling {
            return .cycling
        }
        if activity.walking {
            return .walking
        }
        if activity.automotive {
            return .automotive
        }
        if activity.stationary {
            return .stationary
        }
        return .unknown
    }
}
