import DayStrideCore
import Foundation
import UIKit
import Vision

/// Vision 文字识别实现：按准确度识别中英文，返回逐行结果。
public struct VisionTextRecognizer: TextRecognizing {
    public init() {}

    public func recognizeLines(in data: Data) async throws -> [RecognizedLine] {
        guard let image = UIImage(data: data), let cgImage = image.cgImage else {
            throw TextRecognitionError.emptyImage
        }

        return try await withCheckedThrowingContinuation { continuation in
            let request = VNRecognizeTextRequest { request, error in
                if let error {
                    continuation.resume(throwing: Self.map(error))
                    return
                }
                guard let observations = request.results as? [VNRecognizedTextObservation] else {
                    continuation.resume(returning: [])
                    return
                }
                let lines = observations.compactMap { observation -> RecognizedLine? in
                    guard let candidate = observation.topCandidates(1).first else { return nil }
                    return RecognizedLine(
                        text: candidate.string,
                        confidence: Double(candidate.confidence)
                    )
                }
                continuation.resume(returning: lines)
            }
            request.recognitionLevel = .accurate
            request.recognitionLanguages = ["zh-Hans", "en-US"]
            request.usesLanguageCorrection = true

            let handler = VNImageRequestHandler(cgImage: cgImage)
            do {
                try handler.perform([request])
            } catch {
                continuation.resume(throwing: Self.map(error))
            }
        }
    }

    /// 统一映射到 `TextRecognitionError`，不把底层错误原文带出去。
    private static func map(_ error: Error) -> TextRecognitionError {
        .unsupported
    }
}
