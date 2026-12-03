# Proposal

## Why

规划第 3.1 节技术项 d 要求「多线程与网络」，第 3.2 节的四层 Provider 中 cloud 层尚未落地。当前 `DayStrideCore` 只有陪伴对话抽象与模板兜底，没有可注入、可离线验证的 HTTP 传输抽象，也没有重试与云端 provider。本批补齐这一层，使网络能力可在 CI 内以桩传输完整验收，且不依赖外网、不写入任何密钥。

## What Changes

- 新增 `daystride-network` 能力：`HTTPRequest` / `HTTPResponse` / `HTTPTransport` 传输契约与 `TransportError`。
- 新增 `URLSessionTransport`：真实实现，只写不测（避免 CI 外网依赖），映射超时 / 断网 / 非 HTTP 响应错误。
- 新增 `RetryPolicy`：默认 3 次、基础间隔 500ms，线性递增并夹在 0...5000。
- 新增 `CloudCompanionProvider`：OpenAI 兼容 chat 请求、Bearer 鉴权（key 仅注入）、对 429/5xx/超时/断网按策略重试、对 401/403 与其余 4xx 不重试、响应解析失败统一 `emptyOutput`。
- 配齐 red-green 单测 16 条 + RetryPolicy 2 条，全部使用桩传输，不发真实请求。

## Capabilities

### New Capabilities

- `daystride-network`: 日拱的网络传输契约与云端对话 provider——可注入的 HTTP 抽象、确定性重试策略、密钥不外泄的请求构造与离线可验收的响应处理。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-network/`（四件套 + delta）、`Sources/DayStrideCore/Network/`（6 个文件）、`Tests/DayStrideCoreTests/` 下 2 个测试文件。不修改任何已存在文件；不引入外部依赖；不写 UI；不在仓库写入任何密钥；测试不发起真实网络请求。
