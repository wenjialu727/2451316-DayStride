import Foundation

/// 四层 provider 的层标识。
public enum ProviderLayer: String, Codable, Sendable, CaseIterable {
    /// 意图分类层。
    case classifier
    /// 端侧模型层。
    case onDevice
    /// 云端模型层。
    case cloud
    /// 模板兜底层。
    case template
}

/// 一次对话回复。
public struct CompanionReply: Codable, Sendable, Equatable {
    public let text: String
    public let layer: ProviderLayer
    public let isFallback: Bool

    public init(text: String, layer: ProviderLayer, isFallback: Bool) {
        self.text = text
        self.layer = layer
        self.isFallback = isFallback
    }
}

/// 对话提供方契约：四层共用同一接口，编排层只依赖本协议。
public protocol CompanionProvider: Sendable {
    var layer: ProviderLayer { get }
    func respond(to context: CompanionContext, userMessage: String) async throws -> CompanionReply
}
