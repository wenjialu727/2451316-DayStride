# Proposal

## Why

规划第 2 节 F1 要求「计划 + 打卡」形成闭环。目前 `HabitPlanStore`、`CheckInStore`、`PhotoStore` 三套能力各自独立，缺少把它们串起来的用例层：谁负责同日同习惯的幂等、照片写入失败如何回滚、撤回打卡怎么保证照片不残留、当日概览如何组装。本批新增打卡编排服务，把这些问题在纯逻辑层一次说清，为后续 UI 提供可直接调用的用例。

## What Changes

- 新增 `daystride-checkin-flow` 能力：`CheckInDraft` / `CheckInResult` / `TodayOverviewItem` 输入输出类型。
- 新增 `CheckInService`：`record`（先查后写的幂等、照片先写、追加失败回滚）、`undo`（删照片后删记录，notFound 视为已删除）、`overview`（按计划顺序投影）、`recordCount`（当日计划数与已打卡数）。
- 新增 `MutableCheckInStore` 子协议叠加删除能力，不改 `CheckInStore` 既有契约。
- 配齐 red-green 单测 14 条，全部同步、全部离线（临时目录 + 既有内存存储）。

## Capabilities

### New Capabilities

- `daystride-checkin-flow`: 日拱的打卡编排用例契约——幂等写入、照片与打卡的一致性回滚、可撤回、以及当日概览投影。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `openspec/changes/daystride-checkin-flow/`（四件套 + delta）、`Sources/DayStrideCore/Flow/`（4 个文件）、`Tests/DayStrideCoreTests/` 下 2 个测试文件。只消费既有存储与照片 API，不修改任何已存在文件；不写 UI、不 import UIKit / SwiftUI / Vision、不新增依赖、不使用 async。
