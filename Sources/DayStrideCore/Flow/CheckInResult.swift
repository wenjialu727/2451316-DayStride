import Foundation

/// 一次打卡写入的结果。
public struct CheckInResult: Sendable, Equatable {
    public let checkIn: CheckIn
    /// 本次是否新建了打卡（同日同习惯重复提交为 false）。
    public let wasCreated: Bool
    /// 关联照片文件名；无照片或复用既有记录时为既有值。
    public let photoFilename: String?

    public init(checkIn: CheckIn, wasCreated: Bool, photoFilename: String?) {
        self.checkIn = checkIn
        self.wasCreated = wasCreated
        self.photoFilename = photoFilename
    }
}
