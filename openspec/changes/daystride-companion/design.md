# Design

## Context

参见 `proposal.md` — Why。`DayStrideCore` 已有 `HabitUnit` / `CheckIn`、`CompletionCalculator`、存储与统计，但没有对话层。规划第 3.2 节要求四层 Provider（classifier / onDevice / cloud / template）+ 双分支；第 9 节硬性约束「对话层不编造内容」。开发机为 Windows，无 Swift 工具链；编译与单测在 GitHub Actions（`xcode-27` runner）执行。

## Goals / Non-Goals

**Goals:**

- 固化对话层的数据契约（`CompanionContext` / `CompanionReply`）、四层枚举与 Provider 协议，为后续三层实现提供稳定接口。
- 模板兜底在本批即可交付：只使用 context 已有事实，覆盖完成度 1.0 / 0.0 / nil 三种情境。
- 顺序编排 + 三级降级（providers → fallback → 常量），`reply` 永不 throw。

**Non-Goals:**

- 不实现 classifier / onDevice / cloud 任何一层，不在 Sources 写桩实现（测试内自建 StubProvider）。
- 不写网络客户端、不引入 MLX 或任何第三方依赖、不写 UI、不建 xcodeproj。
- 不做并发竞速、不做流式输出、不做多轮上下文记忆。

## Decisions

1. **四层仅落地抽象与模板层**
   - `ProviderLayer` 枚举固定四个 case；本批只实现 `.template` 的 `TemplateFallbackProvider`，其余三层留给后续批次按同一协议补齐，编排与契约不变。
   - 备选：本批顺手写三个占位实现——会把未验证的行为固化进产品代码，排除。

2. **顺序编排而非并发竞速**
   - `CompanionEngine.reply` 严格按 providers 数组顺序 `await` 逐个尝试，任一成功即返回。理由：对话层可复现性与可测试性优先于首字延迟；并发竞速会让「哪个 provider 胜出」依赖调度，单测与排障都不可靠。
   - 备选：TaskGroup 并发 + 首个成功返回——延迟更优但结果不确定，排除。

3. **「成功」的判定包含非空文本**
   - provider 不抛错但返回全空白文本，视为失败并继续下一个；fallback 同理。避免把空白回复透传给 UI。

4. **模板层信息边界**
   - 只根据 `todayCompletionRate` 选取定性句式，不输出任何数字与百分比，因此不存在「虚构数据」的可能；不引用具体科目名（`recentSubjects` 保留给后续 provider 使用），不给诊断结论。
   - `userMessage` 本批只用于空校验，不把用户文本拼进回复，避免误引用户表述产生「看似事实实为编造」的内容。
   - 文本统一中文、不带 emoji、不使用感叹号；最终输出再做一次 200 字截断兜底。

5. **常量兜底回复**
   - 全部 provider 与 fallback 都失败时返回 `CompanionEngine.constantFallbackReply`：`今天先把最小的一件事做完就好。`，layer `.template`，`isFallback = true`。常量不拼接任何运行时数据，保证降级路径永远安全。

6. **并发安全**
   - `CompanionEngine` 为 struct，只持有 `Sendable` 的 existential 数组；`TemplateFallbackProvider` 为无状态 struct。两者天然 `Sendable`，无需锁。

## Risks / Trade-offs

- **Windows 无法本地编译** → 全部依赖 CI；协议签名、`any` existential 写法（Swift 6）需在提交前逐条核对。
- **顺序编排延迟** → 三层模型全失败时用户等待等于各层超时之和；后续可在 provider 内部实现超时并快速失败，编排层不变。
- **模板层句式固定** → 回复多样性有限；本批目标是「安全兜底」，自然度交给后续模型层。
- **测试内 StubProvider 用 `@unchecked Sendable`** → 通过 NSLock 保护调用计数，仅测试代码使用，不进产品包。
