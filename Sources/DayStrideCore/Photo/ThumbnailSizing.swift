import CoreGraphics

/// 缩略图解码上限的纯计算：点尺寸 × 屏幕倍率。
public enum ThumbnailSizing {
    /// 结果不小于 `pointSize`，`scale` 小于 1 时按 1 处理。
    public static func maxPixelSize(pointSize: CGFloat, scale: CGFloat) -> CGFloat {
        let safePoint = max(pointSize, 1)
        let safeScale = max(scale, 1)
        return safePoint * safeScale
    }
}
