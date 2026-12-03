# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-network`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-network/spec.md` delta（Purpose ≥50 字符，全部 ADDED，4 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-network --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证写明「传输抽象离线验收」「密钥只注入不外泄」「只对幂等读取型失败重试」三条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `CloudCompanionProviderTests.swift` 并内置 StubTransport（按序返回预设响应或抛错、记录请求、NSLock 包在同步私有方法内）：覆盖清单 1（请求体结构）、2（Bearer 与 content-type）、3（系统提示含完成度）、4（nil 时不含「完成度」）、5（正常解析）、6（trim）、7（choices 缺失）、8（content 空）、9（非 JSON）、10（401 单次）、11（429 后成功两次）、12（连续 429 达上限）、13（5xx 后成功）、14（超时用尽）、15（断网用尽）、16（key 不外泄）；验证 16 条用例齐全
- [ ] 2.2 写 `RetryPolicyTests.swift`：覆盖线性增长（500/1000/1500）与 5000 上限；验证 2 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `HTTPRequest.swift`、`HTTPResponse.swift`、`HTTPTransport.swift`（含 `TransportError`）；验证字段与协议签名与 spec 一致
- [ ] 3.2 实现 `URLSessionTransport.swift`（构造 URLRequest、设置超时、映射 URLError、非 HTTP 响应映射 invalidResponse、不打印请求头）；验证代码审查确认无日志泄漏
- [ ] 3.3 实现 `RetryPolicy.swift`（默认 3 次 / 500ms、线性递增、夹 0...5000）；验证覆盖 spec 两个 scenario
- [ ] 3.4 实现 `CloudCompanionProvider.swift`（OpenAI 兼容请求体、系统提示按字段陈述、Bearer 头、状态码分支与重试、响应解析、sleep 注入）；验证覆盖 spec 全部 scenario

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-network --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对本批全部新增 .swift 文件先剥离字符串字面量与注释、再逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 安全自查：全仓库 grep `sk-`、`Bearer sk`、`apiKey` 字面量，确认无真实密钥；确认本批新增文件中 `NSLock.lock()` 均位于同步方法内
- [ ] 4.4 用 `git diff --stat` 自查改动范围只含允许清单；声明本机无 Swift 工具链未本地编译验证；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
