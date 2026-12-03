# Design: daystride-plan-editor

## Context

`AppEnvironment.plans` 是 `any HabitPlanStore`，`applySuggestedIntensityToToday()` 已给出「读今日计划 → 改 → `setPlan` → `refresh()`」的写法。`HabitUnit` 是不可变结构体，`PlanEntry` 落盘结构在上一批刚改成 `[PlanEntry]`。

## Decisions

### 1. 清洗与夹取放 Core 做纯函数，便于复用与单测

`PlanEditing` 提供 `sanitizedSubject`、`sanitizedTimeSlot`、`clampedIntensity`、`upserting`、`removing`。

理由：这些规则要在两个地方一致地生效——编辑表单的按钮禁用条件（科目为空时禁用）与写入环境时的兜底（用户绕过 UI 也写不进空白科目）。放 Core 后 6 条单测锁死边界（12 字截断、10...180 夹取、同 id 覆盖），App 只调用。

### 2. `HabitUnit` 字段与签名不动，避免触发存储格式迁移

新增单元用 `HabitUnit(subject:timeSlot:intensity:)`，`id` 走默认 `UUID()`。

理由：`HabitUnit` 被 `PlanEntry`、`CheckIn`、`TodayOverviewItem` 与多个既有测试引用，任何字段变更都会连带 `Package` 的 Codable 结构与落盘的 JSON 格式。本批只要「用户能写自己的科目」，改模型是把小事做大。

### 3. 删除走整表 `setPlan` 覆盖，不新增存储方法

`removeTodayUnit` 读出今日计划、`PlanEditing.removing` 过滤、再整表写回。

理由：`HabitPlanStore` 的两参与三参 `setPlan` 都是协议要求，新增 `removeUnit` 意味着三个实现（内存、文件、测试桩）都要动，且文件实现要额外处理「删空后是否保留空条目」。整表覆盖复用了上一批已验证的落盘路径，删空后写入空数组与「今天没有计划」的查询语义自然对齐。

### 4. 编辑表单只允许单条新增，批量编辑留待后续

「新增一条」区三个控件 + 一个按钮，提交后清空输入。

理由：批量编辑（一次写多行、拖排序、批量删除）需要草稿态与提交/取消的语义，与今日页「即刻生效」的模型不同。演示需要的是「我能自己加一条政治」，单条新增就能演示完整闭环。

## Risks

- 连点「加入今日计划」会追加多条同名科目：去重按 `id`，同名不同 `id` 是两条独立单元。这是刻意保留的语义（同一天两段数学是合理的），但用户误触时只看到列表变长。
- 删除最后一条后今日页回到「今天还没有计划」空态，周进度（AR）的 `weekPlanned` 也随之减少，AR 入口可能变为禁用。
- `addTodayUnit` 与 `applySuggestedIntensityToToday` 共用同一条「先读后写」路径，两者都不加锁；同一秒内连续调用两次会以最后一次读到的数组为准，前一次的追加会被覆盖。
