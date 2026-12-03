import Foundation

/// 图片尺寸与压缩参数计算：纯函数，无副作用。
public enum ImageSizing {
    /// 长边缩到 `maxEdge`，保持宽高比，四舍五入到整数且每边至少 1；不放大。
    public static func thumbnailSize(
        width: Double,
        height: Double,
        maxEdge: Double
    ) -> (width: Double, height: Double) {
        guard width > 0, height > 0, maxEdge > 0 else {
            return (max(width, 0), max(height, 0))
        }
        let longest = max(width, height)
        guard longest > maxEdge else { return (width, height) }

        let scale = maxEdge / longest
        let scaledWidth = max(1, (width * scale).rounded())
        let scaledHeight = max(1, (height * scale).rounded())
        return (scaledWidth, scaledHeight)
    }

    /// 目标越小质量越低，结果夹在 0.3...1.0；目标不小于原图返回 1.0。
    public static func compressionQuality(originalBytes: Int, targetBytes: Int) -> Double {
        guard originalBytes > 0, targetBytes > 0 else { return 0.3 }
        guard targetBytes < originalBytes else { return 1.0 }
        let ratio = Double(targetBytes) / Double(originalBytes)
        return min(1.0, max(0.3, ratio))
    }
}
