import Foundation

/// 一行识别结果。
public struct RecognizedLine: Codable, Sendable, Equatable {
    public let text: String
    public let confidence: Double

    public init(text: String, confidence: Double) {
        self.text = text
        self.confidence = confidence
    }
}

/// 文字识别错误类型。
public enum TextRecognitionError: Error, Equatable, Sendable {
    /// 图片为空或不可读。
    case emptyImage
    /// 当前平台或配置不支持识别。
    case unsupported
}

/// 文字识别抽象：真实 Vision 实现留待真机批次，本批只固定接口。
public protocol TextRecognizing: Sendable {
    func recognizeLines(in data: Data) async throws -> [RecognizedLine]
}
