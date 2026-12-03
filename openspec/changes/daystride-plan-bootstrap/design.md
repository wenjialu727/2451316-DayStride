# Design: daystride-plan-bootstrap

## Context

`daystride-checkin-flow` 已交付 `CheckInService`，`daystride-app-shell` 已交付可运行的 App，但计划存储始终为空：`HabitPlanStore.setPlan` 只有测试在用，App 侧没有任何写入路径，因此「今日」页恒为「今天还没有计划」，打卡闭环无法在真机上演示。

本批只解决「计划从哪来」这一件事，不涉及照片、复盘统计与传感器。

## Decisions

### 1. 默认计划必须确定性

`DefaultPlanFactory` 是纯函数：只按位置把 `subjects[j]` 与 `slots[j]` 配对，强度按位置固定为 2/2/1，最多 3 个单元。不读取当前时间、不用随机数、不做洗牌。

理由：单元测试可以对三元组逐位断言；演示与截图可复现；不把「今天几号」这类外部状态引入纯逻辑。代价是默认计划永远同一套，但本批只需要「有计划可打卡」，科目/时段的自定义留给后续批次。

### 2. 唯一构造入口是 `PlanValidator`

工厂内部每个单元都调用 `PlanValidator.validate(subject:timeSlot:intensity:)`，不直接 `HabitUnit(subject:...)`。

理由：强度 1...3、科目非空、时段非空这三条约束已经在 `PlanValidator` 里定义并测试过，绕过它就等于维护第二套校验。工厂对空数组的前置判断只是为了给出语义精确的错误（`emptySubject` / `emptyTimeSlot`），而不是替代校验。

### 3. 播种策略「只补空缺、不覆盖」

`bootstrap(from:overwrite:)` 默认 `overwrite == false`：该日已有非空计划就跳过。App 侧不暴露覆盖入口。

理由：用户手改过的计划不应该被一次批量操作重置；「生成默认计划」是补空间，不是重置数据。需要重置时由后续批次提供显式入口。返回值是实际写入天数，App 据此给出「已生成 7 天」或「已存在，未覆盖」两种提示。

### 4. 生成失败整体不写入

先用 `try?` 生成 7 天共用的单元数组，失败直接返回 0，一天都不写；生成成功后才逐日写入。

理由：宁可 0 天，也不要有半周脏计划。失败路径不抛出，是因为调用方（设置页按钮）没有可用的补救动作，抛出只会把错误处理推给 UI；`startupNotice` 的提示语义由 App 侧统一承担。

副作用：同一批 7 天使用同一组单元 identifier。`HabitUnit` 的身份即「习惯单元」，同一习惯跨日重复出现是符合语义的；`CheckInService` 只在同一日历日内按 `habitId` 匹配，不存在跨日串号。

### 5. 七天边界由注入的 `Calendar` 决定

起始日取 `calendar.startOfDay(for: start)`，后续用 `calendar.date(byAdding:.day)` 递推，不用 86400 秒硬加。

理由：日历日不等于固定秒数，注入 `Calendar` 让测试可以固定时区，也避免夏令时地区出现「第七天少一小时」的漂移。

## Risks

- `InMemoryHabitPlanStore.setPlan` 用 `Calendar.current.startOfDay` 作键、查询用传入 `calendar.isDate(inSameDayAs:)`，两者时区不一致时可能查不到。本批沿用现状不修（属既有实现），测试统一使用 `Calendar.current` 规避；真机与 App 均使用默认日历，不受影响。
- 默认计划仅 3 个单元，覆盖不了真实备考强度；属本批范围的刻意取舍。
