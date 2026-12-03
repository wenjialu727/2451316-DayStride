# Design: daystride-cloud-ai

## Context

`daystride-network` 交付了 `HTTPRequest` / `HTTPResponse` / `HTTPTransport` / `URLSessionTransport` / `RetryPolicy` / `CloudCompanionProvider`，`daystride-companion` 交付了 `CompanionEngine` 与 `TemplateFallbackProvider`。但 App 侧 `companion` 始终是 `providers: [] + TemplateFallbackProvider()`：云端 provider 从未被构造，用户也没有任何输入密钥的入口。本批把最后一段接上。

## Decisions

### 1. 密钥存钥匙串，不存 Info.plist 与源码

`KeychainSecretStore` 用 `kSecClassGenericPassword` + 固定 service/account，写入 `kSecAttrAccessibleAfterFirstUnlock`，不设 `kSecAttrSynchronizable`。

理由：密钥不能进仓库（会被扫描、被复制到复现环境），也不该进构建产物（Info.plist 随包分发、可被解包）。钥匙串是本机、加密、随 App 卸载清除的边界，语义最贴近「用户自己的机器上的一把钥匙」。不设 `synchronizable` 是有意选择：不同步到 iCloud，减少密钥离开本机的路径。

`save` 先 `SecItemDelete` 再 `SecItemAdd`，是因为钥匙串对同一 service+account 不允许重复项，而 `SecItemUpdate` 在「不存在」时还要再分支；先删后加是两步确定成功/失败的简单写法。

### 2. 未配置密钥时 providers 为空，行为与上一批完全一致

`rebuildCompanion(apiKey: nil)` 得到 `CompanionEngine(providers: [], fallback: TemplateFallbackProvider())`。

理由：批次 7 已验收「无 provider 时仍能给出模板回复且永不 throw」，这是既有的安全兜底；本批不改变这条路径的任何语义，只是给它加了一个「可以有 provider」的分支。

### 3. 工厂只做输入合法性 + 构造，不做连通性测试

`CloudProviderFactory.makeProvider` 只判断三件事：密钥 trim 后非空、endpoint 能解析且 scheme 是 https、model trim 后非空。不发请求、不打印、不落错误。

理由：App 启动即 `send` 一次会导致冷启动变慢、无网时报错、以及最坏情况下把密钥用在一次非用户意图的请求上。合法性判断已经能拦住绝大多数配置错误（尤其是 http 明文端点的误配），真实可用性交给用户按发送时自然验证；设置页因此也不放「测试连接」按钮。

### 4. 会话内改密钥即重建 CompanionEngine

`companion` 从 `let` 改为 `private(set) var`，`saveCloudKey` / `clearCloudKey` 立即重建。`CompanionView.send()` 每次发送前读取 `environment.companion` 的当前值。

理由：引擎是无状态值类型（`struct CompanionEngine`，provider 数组不可变），重建成本近似于新建一个数组；相比之下若在 App 启动时缓存，用户改完密钥必须重启才生效，演示与真机体验都不成立。重建时机限定在「用户明确保存/清除」两个动作，不做自动轮询。

### 5. 回复来源在气泡下方以 caption 标注

`Message` 增加 `layerLabel: String?`，回复固定写 `云端回复` 或 `本地模板回复`，用户消息为 nil。

理由：四层抽象的价值在于用户能感知「这句话是谁说的」。若云端请求失败降级到模板，用户看到的是模板文案却以为模型答的，会误判模型质量；一行 caption 就把这件事讲清楚。用 `reply.layer == .cloud` 判断而不是 `isFallback`，因为分类器/端侧层将来接入时文案还要继续细分，而 `layer` 已经是权威来源。

## Risks

- 钥匙串在模拟器与真机行为一致，但 CI 里的 App job 只做编译，不会真的读写钥匙串；密钥链路径的失败分支（`save` 返回 false）只能靠人工在真机验证。
- `kSecAttrAccessibleAfterFirstUnlock` 意味着设备重启后首次解锁前读不到密钥，届时会退回模板回复；这是安全与可用性的刻意取舍。
- 工厂构造时把 transport 默认成 `URLSessionTransport()`，即 `.shared` 会话；没有单独的超时与缓存策略，沿用既有默认值。
