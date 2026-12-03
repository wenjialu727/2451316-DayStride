import ImageIO
import UIKit

/// 缩略图解码缓存：按「文件名 + 目标像素」键缓存，避免列表反复全图解码。
/// 只在主线程使用：`NSCache` 非 Sendable，Swift 6 下静态持有必须隔离到主 actor。
@MainActor
enum PhotoThumbnailCache {
    private static let cache = NSCache<NSString, UIImage>()

    static func cachedImage(for filename: String, maxPixelSize: CGFloat) -> UIImage? {
        cache.object(forKey: key(for: filename, maxPixelSize: maxPixelSize))
    }

    static func image(for filename: String, data: Data, maxPixelSize: CGFloat) -> UIImage? {
        if let cached = cachedImage(for: filename, maxPixelSize: maxPixelSize) {
            return cached
        }
        guard let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: maxPixelSize
        ]
        guard let cgImage = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        let image = UIImage(cgImage: cgImage)
        cache.setObject(image, forKey: key(for: filename, maxPixelSize: maxPixelSize))
        return image
    }

    private static func key(for filename: String, maxPixelSize: CGFloat) -> NSString {
        "\(filename)#\(Int(maxPixelSize))" as NSString
    }
}
