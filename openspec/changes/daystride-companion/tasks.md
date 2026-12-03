# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-companion`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-companion/spec.md` delta（Purpose ≥50 字符，全部 ADDED，4 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-companion --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证写明「四层仅落地抽象与模板层」「顺序编排而非并发竞速」「模板层信息边界」三条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `CompanionEngineTests.swift` 并内置 StubProvider（可配置返回 / 抛错 / 延迟、NSLock 记录调用次数）：覆盖清单 1（首个成功短路）、2（抛错跳下一个）、3（空白文本视为失败）、4（全部失败用 fallback）、5（fallback 失败返回常量）、6（永不 throw，含空数组）；验证 6 条用例齐全
- [ ] 2.2 写 `TemplateFallbackProviderTests.swift`：覆盖清单 7（1.0 含「全部」且无「完成 0」）、8（0.0 无「全部完成」）、9（nil 无数字与百分号）、10（全空格抛 emptyOutput）、11（长输入下输出 ≤200 字）、13（无 emoji 标量）；验证 6 条用例齐全
- [ ] 2.3 写 `CompanionReplyTests.swift`：覆盖清单 12（CompanionReply 与 CompanionContext Codable 往返相等）；验证 1 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `CompanionContext.swift`（public struct，Codable/Sendable/Equatable，5 个字段）；验证字段与 spec 一致
- [ ] 3.2 实现 `ProviderError.swift`（emptyOutput / unavailable / timeout）与 `CompanionProvider.swift`（ProviderLayer 四 case、CompanionProvider 协议、CompanionReply）；验证枚举 case 与协议签名与 spec 一致
- [ ] 3.3 实现 `TemplateFallbackProvider.swift`（空输入抛 emptyOutput；1.0 / 0.0 / nil 三分支定性文案；无数字、无 emoji、≤200 字）；验证覆盖 spec 全部 scenario
- [ ] 3.4 实现 `CompanionEngine.swift`（顺序尝试、空白视为失败、fallback 降级、常量兜底、永不 throw）；验证覆盖 spec 全部 scenario

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-companion --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对本批全部新增 .swift 文件先剥离字符串字面量与注释、再逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 用 `git diff --stat` 自查改动范围只含允许清单；声明本机无 Swift 工具链未本地编译验证，构建与单测由助手 CI 执行；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
