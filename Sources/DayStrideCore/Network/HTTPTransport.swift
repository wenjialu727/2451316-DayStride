import Foundation

/// 传输层错误类型。
public enum TransportError: Error, Equatable, Sendable {
    /// 当前无网络连接。
    case notConnected
    /// 请求超时。
    case timedOut
    /// 响应不是有效的 HTTP 响应。
    case invalidResponse
}

/// HTTP 传输契约：实现可为真实 URLSession 或测试桩，调用方只依赖协议。
public protocol HTTPTransport: Sendable {
    func send(_ request: HTTPRequest) async throws -> HTTPResponse
}
