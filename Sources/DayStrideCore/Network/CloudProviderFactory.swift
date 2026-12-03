import Foundation

/// 云端 provider 工厂：只做输入合法性判断与构造，不发网络请求、不打印任何内容。
public enum CloudProviderFactory {
    /// 默认的 DeepSeek chat 兼容端点。
    public static let defaultEndpointString = "https://api.deepseek.com/chat/completions"
    /// 默认模型名。
    public static let defaultModel = "deepseek-chat"

    /// 构造云端 provider；密钥为空、端点不是 https 或模型为空时返回 nil。
    public static func makeProvider(
        apiKey: String,
        endpointString: String = defaultEndpointString,
        model: String = defaultModel,
        transport: any HTTPTransport = URLSessionTransport()
    ) -> CloudCompanionProvider? {
        let trimmedKey = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else { return nil }

        guard let url = URL(string: endpointString), url.scheme?.lowercased() == "https" else {
            return nil
        }

        let trimmedModel = model.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedModel.isEmpty else { return nil }

        return CloudCompanionProvider(
            transport: transport,
            endpoint: url,
            apiKey: trimmedKey,
            model: trimmedModel
        )
    }
}
