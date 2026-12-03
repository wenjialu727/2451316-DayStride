# Proposal: daystride-motion

## Why

课程要求「c 至少两类传感器」，当前 App 一类都没有：所有反馈都来自用户手动打卡，自律提醒无法贴合真实活动量。CoreMotion 的计步器与活动识别是两个独立的系统服务，正好满足「两类传感器」的要求，也能给今日页一个不依赖用户输入的客观信号。

## What Changes

- Core 新增平台中立的三件套：`MotionSnapshot` / `MotionActivityKind`（模型）、`MotionSummarizer` + `MotionSummary`（纯函数汇总）、`MotionProviding`（provider 协议），不 import CoreMotion。
- App 新增 `CoreMotionProvider`：`CMPedometer` 读今日零点至当前的步数、`CMMotionActivityManager` 读最近一小时的活动类型，两次独立查询。
- `AppEnvironment` 新增 `motion`、`motionSummary` 与 `loadMotion()`。
- 今日页在计划列表之前新增「今日活动」分区，并加 `.task` 触发读取。
- `project.yml` 的 Info.plist 增加 `NSMotionUsageDescription`。

## Impact

- 受影响能力：新增 `daystride-motion`。
- 受影响代码：`Sources/DayStrideCore/Motion/`（新增 3 文件）、`Tests/DayStrideCoreTests/MotionSummarizerTests.swift`（新增）、`App/Motion/CoreMotionProvider.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/TodayView.swift`、`project.yml`（修改）。
- 范围：只做读取与展示。不写健康数据、不后台采集、不做活动历史分析、不引入第三方依赖。
- 不受影响：Core 既有文件与既有测试、其余视图、`Package.swift`、CI 工作流。
