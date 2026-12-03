# Proposal

## Why

规划第 2 节 F3 要求「周复盘与自适应」：根据一周的完成情况给出复盘建议，并据此微调下周计划强度。当前 `DayStrideCore` 已有完成度、存储、统计与陪伴对话，但缺少把「统计」转成「可执行建议」与「计划调整」的确定性内核。本批落地这套纯逻辑，使周复盘可在 CI 脱离 UI 与模型验证，并为后续复盘页面提供稳定数据契约。

## What Changes

- 新增 `daystride-adaptive` 能力：`SubjectStat` 按科目统计输入、`SuggestionKind` / `ReviewSuggestion` / `WeeklyReview` 建议模型。
- 新增 `WeeklyReviewComposer`：按固定阈值（<0.5 / 0.5–0.8 / >=0.8 且计划数 >=3 / >=0.8 且计划数 <3）生成确定性建议，连续打卡 >=7 天追加全局建议，输出受 `maxSuggestions` 截断（全局优先，单科目按完成度升序）。
- 新增 `PlanAdjuster`：只调整 `intensity`（每次 ±1，夹在 1...3），`id` / `subject` / `timeSlot` 与顺序均不变，找不到统计的单元原样保留。
- 配齐 red-green 单测 15 条（含下界 0.5 与临界 0.79 分开测）。

## Capabilities

### New Capabilities

- `daystride-adaptive`: 日拱的周复盘与计划自适应契约——按科目统计、确定性复盘建议生成、以及只调整强度的计划微调，全部为同步纯函数，无随机、无模型参与。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-adaptive/`（四件套 + delta）、`Sources/DayStrideCore/Adaptive/`（5 个文件）、`Tests/DayStrideCoreTests/` 下 3 个测试文件。不修改任何已存在文件；不引入外部依赖；不写 UI；全部同步纯函数，无异步代码。
