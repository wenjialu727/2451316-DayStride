import DayStrideCore
import Foundation
import ImageIO
import UIKit

/// 打卡照片载荷：解码相册原图、按长边限量缩放，并用已测的压缩曲线编码为 JPEG。
public enum ImagePayload {
    /// 缩放后的长边上限（像素）。
    public static let maxEdge: CGFloat = 1440
    /// 压缩目标字节数。
    public static let targetBytes: Int = 1_000_000

    /// 生成缩略 JPEG；无法解码、无法取缩略图或无法编码时返回 nil。
    public static func downscaledJPEG(from data: Data) -> Data? {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }

        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceThumbnailMaxPixelSize: Int(maxEdge),
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceShouldCacheImmediately: true
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }

        let quality = ImageSizing.compressionQuality(
            originalBytes: data.count,
            targetBytes: targetBytes
        )
        return UIImage(cgImage: cgImage).jpegData(compressionQuality: quality)
    }
}
