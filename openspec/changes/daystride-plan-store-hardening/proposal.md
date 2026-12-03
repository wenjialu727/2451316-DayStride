# Proposal: daystride-plan-store-hardening

## Why

计划存储有两个隐患：

1. 写入用 `Calendar.current.startOfDay(for:)` 建键，查询却按调用方传入的 calendar 判定「同一天」。两者时区不一致时，23:30 写入的计划在同日 00:10 查不到，用户会看到「今天没有计划」。
2. `JSONFileHabitPlanStore` 落盘结构是 `[Date: [HabitUnit]]`，JSON 里是一条键值对平铺的数组，既不可读也经不起字段演进。

## What Changes

- `HabitPlanStore` 协议新增带 calendar 的写入要求，并给三参版本提供默认实现，保证只实现两参的既有测试桩继续编译。
- `InMemoryHabitPlanStore`、`JSONFileHabitPlanStore` 的键统一由调用方传入的 calendar 归一；两参入口转发三参实现。
- 新增 `PlanEntry`，`JSONFileHabitPlanStore` 改存 `[PlanEntry]`，同时兼容读取旧字典格式并摊平。
- 新增 `HabitPlanStoreHardeningTests` 八条用例覆盖上述行为。

## Impact

- 受影响能力：新增 `daystride-plan-store-hardening`。
- 受影响代码：`Sources/DayStrideCore/Storage/HabitPlanStore.swift`、`InMemoryHabitPlanStore.swift`、`JSONFileHabitPlanStore.swift`（修改）、`PlanEntry.swift`（新增）、`Tests/DayStrideCoreTests/HabitPlanStoreHardeningTests.swift`（新增）。
- 范围：只做 Core 存储与单测。不动 App、不改 `setPlan` 的非 throws 语义、不改任何既有测试。
- 不受影响：Core 其余文件、App 全部代码、`Package.swift`、`project.yml`、CI 工作流。
