import Foundation

/// 圆环的一个扇区：占据 `[startFraction, endFraction)` 的比例区间，是否已填由完成单元数决定。
public struct RingSegment: Sendable, Equatable {
    public let index: Int
    public let startFraction: Double
    public let endFraction: Double
    public let isFilled: Bool

    public init(index: Int, startFraction: Double, endFraction: Double, isFilled: Bool) {
        self.index = index
        self.startFraction = startFraction
        self.endFraction = endFraction
        self.isFilled = isFilled
    }
}

/// 圆环几何计算：把计划单元数与已完成数折算成等分扇区，纯函数。
public enum RingGeometry {
    /// 相邻扇区之间留出的间隙占单槽的比例。
    public static let defaultGapFraction: Double = 0.08
    /// 单个扇区可取的最小比例，避免计划数很大时扇区宽度归零。
    public static let minimumUsableRatio: Double = 0.1

    /// 按 `planned` 等分圆周，前 `completed` 个扇区标记为已填。
    public static func segments(
        planned: Int,
        completed: Int,
        gapFraction: Double = defaultGapFraction
    ) -> [RingSegment] {
        guard planned > 0 else { return [] }

        let done = min(max(0, completed), planned)
        let slot = 1 / Double(planned)
        let usable = max(slot - gapFraction * slot, slot * minimumUsableRatio)

        return (0..<planned).map { index in
            let start = Double(index) * slot
            let end = start + usable
            return RingSegment(
                index: index,
                startFraction: start,
                endFraction: end,
                isFilled: index < done
            )
        }
    }

    /// 整体完成度，夹在 0...1；无计划返回 0。
    public static func overallFraction(planned: Int, completed: Int) -> Double {
        guard planned > 0 else { return 0 }
        return min(max(0, Double(completed) / Double(planned)), 1)
    }
}
