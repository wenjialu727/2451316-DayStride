# Design

## Context

参见 `proposal.md` — Why。`DayStrideCore` 已有 `CompanionProvider` 协议、`CompanionReply`、`ProviderError`（emptyOutput / unavailable / timeout）与 `CompanionContext`。本批在 `Network/` 下新增传输抽象与 cloud 层实现，不改动 Companion 目录任何文件。开发机为 Windows，无 Swift 工具链；编译与单测在 GitHub Actions（`xcode-27` runner）执行，且不得依赖外网。

## Goals / Non-Goals

**Goals:**

- 传输抽象可注入，测试用桩传输即可覆盖请求构造、状态码分支与重试语义，完全离线。
- 重试策略确定、可单测（线性递增 + 5000 上限）。
- 密钥只经初始化注入，永不进入错误、日志与回复文本。

**Non-Goals:**

- 不把 `URLSessionTransport` 放进单测（避免 CI 外网依赖），只写实现并在代码层面映射错误。
- 不做流式响应、不做并发竞速、不写 UI、不引入第三方 HTTP 库。
- 不在仓库任何文件中写入真实 key / token / 内网地址。

## Decisions

1. **传输抽象隔离网络**
   - `HTTPTransport` 只暴露 `send(_:) async throws -> HTTPResponse`；`CloudCompanionProvider` 依赖协议而非 URLSession。测试注入 `StubTransport` 按序返回预设响应或抛错，并记录收到的请求，从而离线验收请求体、请求头与重试次数。
   - 备选：直接 mock URLProtocol 驱动 URLSession——会引入真实 session 生命周期与平台差异，且更容易意外发起真实请求，排除。

2. **密钥只走注入，安全为硬约束**
   - `apiKey` 仅用于拼 `Authorization: Bearer <key>`；所有失败路径只抛无载荷的 `ProviderError` case，天然不可能带上 key；`CompanionReply.text` 只来自响应 content 的 trim 结果。
   - `URLSessionTransport` 不打印任何请求头，避免日志泄漏。

3. **重试只对幂等读取型失败生效**
   - 429 / 5xx / 传输超时 / 断网才重试；401/403 与其余 4xx 直接失败，避免对鉴权错误或非法请求做无意义重试。
   - 重试次数以 `maxAttempts`（默认 3）为总请求上限；重试间隔取 `delayMilliseconds(afterAttempt:)`，由注入的 `sleep` 执行，测试注入空实现以获得确定性。

4. **响应解析宽松但输出严格**
   - `choices` / `message` / `content` 全部按可选解码；任一缺失、JSON 不合法、或 trim 后为空，统一 `ProviderError.emptyOutput`，且不重试（重试同一份坏响应没有意义）。

5. **系统提示只陈述存在的事实**
   - 逐字段判断：完成度非 nil 才写「今日完成度 N%」；计划数 / 打卡数 / 连续天数仅在大于 0 时写；科目列表非空才写。因此 `todayCompletionRate` 为 nil 时提示中不会出现「完成度」字样。

6. **测试内桩传输的锁使用**
   - `StubTransport` 为 `final class` + `NSLock` + `@unchecked Sendable`；`send` 是异步方法，因此加锁读写一律包进同步私有方法与同步计算属性，避免 `noasync` 的 `NSLock.lock()` 编译错误。

## Risks / Trade-offs

- **`URLSessionTransport` 未进单测** → 其错误映射只能靠代码审查与后续手工联调验证；换取 CI 完全不依赖外网。
- **重试增加延迟** → 最坏情况 maxAttempts 次串行请求；对话层有模板兜底，用户不会长时间无响应。
- **系统提示为固定中文模板** → 表达单一但可解释；后续可在不改契约的前提下调整文案。
- **Windows 无法本地编译** → 依赖 CI；提交前逐条核对签名、`@Sendable` 闭包与默认参数。
