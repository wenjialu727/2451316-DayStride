# Proposal

## Why

F2 陪伴对话是日拱的核心差异化能力，但到目前为止 `DayStrideCore` 只有模型、完成度、存储与统计，没有任何对话层的抽象。规划第 3.2 节要求「四层 Provider 抽象 + 双分支」，第 9 节协作规则硬性禁止对话层编造内容。本批先把 Provider 抽象、模板兜底与顺序编排的纯逻辑落地，使后续接入分类器 / 端侧 / 云端模型时只需新增实现、不改编排，且当前阶段即可在 CI 脱离网络与 UI 验证。

## What Changes

- 新增 `daystride-companion` 能力：`CompanionContext` 数据契约、`CompanionProvider` 协议与 `ProviderLayer` / `CompanionReply` 模型、`ProviderError` 错误类型。
- 新增 `TemplateFallbackProvider`：纯本地规则生成的中文回复，只使用 context 中已存在的事实，不虚构科目与数据、不给医学或心理结论；空输入抛 `ProviderError.emptyOutput`；覆盖完成度 1.0 / 0.0 / nil 三种情境。
- 新增 `CompanionEngine`：按 providers 顺序严格串行尝试，全部失败时调用 fallback，fallback 也失败时返回固定兜底文案，`reply` 永不 throw。
- 配齐 red-green 单测 13 条，测试内自建 StubProvider，不向 Sources 写任何桩实现。

## Capabilities

### New Capabilities

- `daystride-companion`: 日拱陪伴对话的地基契约——上下文数据、四层 Provider 抽象、模板兜底的信息边界与顺序编排的降级语义，为后续接入 classifier / onDevice / cloud 三层提供稳定接口。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-companion/`（四件套 + delta）、`Sources/DayStrideCore/Companion/`（5 个文件）、`Tests/DayStrideCoreTests/` 下 3 个测试文件。不修改任何已存在文件；不引入外部依赖；不写网络客户端与 UI；不建 xcodeproj。
