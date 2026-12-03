# Design

## Context

参见 `proposal.md` — Why。`DayStrideCore` 已有 `HabitUnit`（`id` / `subject` / `timeSlot` / `intensity`，intensity 1...3）、`CompletionCalculator` 与 `WeeklySummaryCalculator`。本批在其上增加「统计 → 建议 → 计划微调」的纯逻辑，全部同步、无副作用。开发机为 Windows，无 Swift 工具链；编译与单测在 GitHub Actions（`xcode-27` runner）执行。

## Goals / Non-Goals

**Goals:**

- 固化复盘数据契约：`SubjectStat`、`SuggestionKind`、`ReviewSuggestion`、`WeeklyReview`。
- 用确定性阈值生成建议，条数可控、截断顺序明确（全局优先，单科目按完成度升序）。
- 计划调整只动 `intensity`，保证既有习惯单元 `id` 与顺序稳定。

**Non-Goals:**

- 不做自然语言生成、不接任何模型、不做随机扰动，建议文案为固定模板拼接事实数值。
- 不计算周内完成度本身（输入由调用方按 `CompletionCalculator` 口径给出）。
- 不写 UI、不建 xcodeproj、不引入外部依赖、不写异步代码。

## Decisions

1. **建议完全由确定性阈值导出**
   - 四级阈值：`<0.5` → reduceIntensity；`[0.5, 0.8)` → rerouteTimeSlot；`>=0.8 且 plannedUnitCount >= 3` → increaseIntensity；`>=0.8 且 plannedUnitCount < 3` → keepSteady。
   - 理由：无随机、无模型参与，任何输入的结果可复现，便于验收与答辩逐条解释；边界（0.5、0.8）行为在 spec 中显式固定。
   - 备选：按历史趋势加权打分——需要更多状态且难以离线验收，排除。

2. **截断顺序：先全局后单科目，单科目按完成度升序**
   - 生成后先组装 `[全局建议] + 单科目建议`，单科目用「完成度升序、同值保持输入原序」的稳定排序，再取前 `maxSuggestions` 条。
   - 理由：完成度越低的科目越需要先被提醒；全局建议（连续打卡）优先级最高，避免被截断掉。
   - `maxSuggestions <= 0` 时返回空建议数组（用 `max(0, _)` 防御，不崩溃）。

3. **headline 只陈述可验证事实**
   - 非空输入：`本周共涉及 N 个科目，以下是复盘建议`，N 为输入 `subject` 去重计数；空输入：`本周还没有可复盘的计划`。
   - 不写「本周进步很大」这类无输入支撑的评价。

4. **reason 文案只引用输入中的事实与数值**
   - 形如 `「数学」本周完成度 30%，低于 50%，建议下调练习强度。`，百分比由 `completionRate` 取整得出，计划数与完成度均来自 `SubjectStat`；不出现医学或心理结论。

5. **调整只改 intensity，不重建计划**
   - 逐单元按 `subject` 匹配首条 `SubjectStat`，计算新强度后以 `HabitUnit(id:subject:timeSlot:intensity:)` 重建该单元，`id` / `subject` / `timeSlot` 原样传入；无匹配的单元直接返回原实例。顺序用 `map` 天然保持，长度不变。
   - 理由：习惯单元 `id` 是打卡记录的外键，重建计划会破坏历史关联；只调强度是安全的最小变更。

6. **全部同步纯函数，无锁、无异步**
   - 所有类型为 struct / enum，无共享可变状态，天然 `Sendable`，不需要 NSLock，也不存在 async 上下文锁调用问题。

## Risks / Trade-offs

- **阈值硬编码** → 后续若要 A/B 调整阈值需改代码并更新 spec；本批以可解释性优先。
- **同科目多条统计** → 取首条匹配；调用方应保证按科目聚合唯一，spec 已隐含该前提。
- **文案模板固定** → 表达单一；这是「可验收」换来的代价，自然语言层留给后续批次。
- **Windows 无法本地编译** → 依赖 CI；提交前逐条核对函数签名与 `Codable` 合成条件。
