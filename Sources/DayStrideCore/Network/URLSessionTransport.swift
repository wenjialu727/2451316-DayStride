import Foundation

/// 基于 URLSession 的真实传输实现，仅在本批写下实现、不进入单测（避免 CI 外网依赖）。
///
/// 不打印、不记录任何请求头，避免 Authorization 泄漏。
public final class URLSessionTransport: HTTPTransport, @unchecked Sendable {
    private let session: URLSession
    private let timeoutSeconds: TimeInterval

    public init(session: URLSession = .shared, timeoutSeconds: TimeInterval = 30) {
        self.session = session
        self.timeoutSeconds = timeoutSeconds
    }

    public func send(_ request: HTTPRequest) async throws -> HTTPResponse {
        var urlRequest = URLRequest(url: request.url)
        urlRequest.httpMethod = request.method
        urlRequest.httpBody = request.body
        urlRequest.timeoutInterval = timeoutSeconds
        for (field, value) in request.headers {
            urlRequest.setValue(value, forHTTPHeaderField: field)
        }

        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await session.data(for: urlRequest)
        } catch let urlError as URLError {
            switch urlError.code {
            case .timedOut:
                throw TransportError.timedOut
            case .notConnectedToInternet, .networkConnectionLost:
                throw TransportError.notConnected
            default:
                throw TransportError.invalidResponse
            }
        }

        guard let httpResponse = response as? HTTPURLResponse else {
            throw TransportError.invalidResponse
        }
        return HTTPResponse(statusCode: httpResponse.statusCode, body: data)
    }
}
