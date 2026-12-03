import DayStrideCore
import UIKit
import Vision

/// 端侧场景分类：用系统内置的图像分类器识别打卡照片的主要场景，不下载模型、不发网络请求。
public enum PhotoSceneClassifier {
    /// 对给定图片做一次分类；无法取图、分类失败或没有结果时返回 nil。
    public static func insight(for image: UIImage) async -> SceneInsight? {
        guard let cgImage = image.cgImage else { return nil }

        return await withCheckedContinuation { continuation in
            let request = VNClassifyImageRequest { request, error in
                guard error == nil,
                      let observations = request.results as? [VNClassificationObservation],
                      let top = observations.first else {
                    continuation.resume(returning: nil)
                    return
                }
                continuation.resume(
                    returning: SceneTagMapper.insight(
                        identifier: top.identifier,
                        confidence: Double(top.confidence)
                    )
                )
            }

            let handler = VNImageRequestHandler(cgImage: cgImage)
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(returning: nil)
            }
        }
    }
}
