# Proposal: daystride-plan-bootstrap

## Why

App 骨架已能在「今日」页展示计划并打卡，但计划存储始终为空：用户没有任何入口让某一天拥有计划，打卡闭环在真机与演示中走不通。本批补上最小的「计划从哪来」：Core 侧提供确定性的默认周计划生成器与播种服务，App 侧在设置页给一个按钮，一键写入本周七天计划。

## What Changes

- 新增 `DefaultPlanFactory`：纯函数、无随机、无时间依赖，把科目与时段按位配对并用 `PlanValidator` 构造 `HabitUnit`，最多 3 个单元，强度 2/2/1。
- 新增 `PlanBootstrapper`：以 `start` 所在日历日起连续 7 天向 `HabitPlanStore` 写计划，默认「只补空缺、不覆盖」，返回实际写入天数；生成单元失败时整体不写入、返回 0、不抛出。
- `AppEnvironment` 新增 `bootstrapper` 属性与 `bootstrapDefaultPlan()`：调用播种、刷新今日状态，并按写入天数写入中文提示。
- `SettingsView` 新增「计划」分区与「生成本周默认计划」按钮。

## Impact

- 受影响能力：新增 `daystride-plan-bootstrap`。
- 受影响代码：`Sources/DayStrideCore/Flow/DefaultPlanFactory.swift`、`Sources/DayStrideCore/Flow/PlanBootstrapper.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/SettingsView.swift`（修改）。
- 不受影响：既有 store / validator / service / 视图结构、`Package.swift`、`project.yml`、CI 工作流。App 仍只消费 SwiftPM 包，不引入依赖、不引入并发原语。
