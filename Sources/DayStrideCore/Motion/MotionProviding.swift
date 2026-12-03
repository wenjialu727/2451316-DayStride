import Foundation

/// 运动数据来源契约：Core 侧只声明接口，不感知任何平台传感器框架。
///
/// 实现方在设备不支持、无权限或查询失败时返回 nil。
public protocol MotionProviding: Sendable {
    func todaySnapshot() async -> MotionSnapshot?
}
