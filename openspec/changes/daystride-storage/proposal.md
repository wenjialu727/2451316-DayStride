# Proposal

## Why

上一批 `daystride-foundation` 已建立 `HabitUnit` / `CheckIn` 领域模型与完成度纯逻辑，但数据只存在于调用方的局部变量中，进程重启即丢失，也缺少周复盘所需的连续打卡天数与周汇总统计。为支撑规划中 C3（数据模型 + Core 逻辑）向 C4（存储与统计）的推进，以及后续 F1 计划与打卡、F3 周复盘，需要在 `DayStrideCore` 内补上可替换的存储协议（内存 + JSON 落盘两套实现）与 streak / 周汇总纯逻辑，并保持纯 Foundation、可在 CI 脱离模拟器验证。

## What Changes

- 新增 `daystride-storage` 能力：打卡存储协议 `CheckInStore` 与计划存储协议 `HabitPlanStore`（均 `Sendable`），以及各自的内存实现与 JSON 文件实现。
- 新增 `StoreError`（`duplicateId` / `corruptFile` / `ioFailure`）。
- JSON 实现以 `Codable` 数组落盘到注入的文件 URL，加载时文件不存在视为空、JSON 解析失败抛 `corruptFile`；写操作每次全量覆写；内部用锁保护读写，支持并发调用。
- 存储层不做业务去重：同一 `habitId` 同日多条打卡存储层允许保留，去重口径属于 `CompletionCalculator`。
- 新增 `StreakCalculator`：以终点日期（含当日）往回数连续「有至少一条打卡」的日历日；终点当日无打卡时从终点前一天开始数；无任何打卡返回 0。
- 新增 `WeeklySummaryCalculator`：对给定周（注入周起始日期与日历，默认 7 天）输出逐日完成度（复用 `CompletionCalculator`，无计划日为 `nil`）与整周汇总（有计划日数、已打卡单元合计等），输出 `Codable` 结构体。
- 配齐 red-green 单测 16 条，CI 的 `swift build` / `swift test` 验证。

## Capabilities

### New Capabilities

- `daystride-storage`: 日拱的打卡 / 计划存储契约与两套实现（内存、JSON 文件），以及连续打卡天数与周完成度汇总统计的行为契约，为后续持久化迁移、打卡闭环与周复盘提供可替换的基础。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-storage/`（四件套 + delta）、`Sources/DayStrideCore/Storage/`（7 个文件）、`Sources/DayStrideCore/Logic/` 下 `StreakCalculator.swift` 与 `WeeklySummaryCalculator.swift`、`Tests/DayStrideCoreTests/` 下对应测试文件。不修改上一批任何已验收文件；不引入外部依赖；不写 UI / 网络 / 模型代码；不建 xcodeproj。
