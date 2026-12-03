import Foundation

/// 打卡存储契约：实现可为内存或持久化，调用方只依赖协议。
///
/// 存储层不做业务去重：同一 `habitId` 同日的不同 id 打卡全部保留；
/// 去重口径属于 `CompletionCalculator`。
public protocol CheckInStore: Sendable {
    /// 追加一条打卡；`id` 已存在时抛 `StoreError.duplicateId`。
    func append(_ checkIn: CheckIn) throws
    /// 返回指定日历日的打卡记录。
    func checkIns(onDay day: Date, calendar: Calendar) -> [CheckIn]
    /// 返回全部打卡记录。
    func allCheckIns() -> [CheckIn]
}

public extension CheckInStore {
    /// 默认以 `Calendar.current` 判定日历日。
    func checkIns(onDay day: Date) -> [CheckIn] {
        checkIns(onDay: day, calendar: .current)
    }
}
