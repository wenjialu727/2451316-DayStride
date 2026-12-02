# Proposal

## Why

日拱（DayStride）仓库目前只有骨架（README、AGENTS、CI、scripts），没有任何领域代码或行为规范。后续打卡闭环、AI 自动归类、陪伴对话与周复盘都依赖一组稳定、可单测的核心模型与纯逻辑，因此需要先建立 OpenSpec 规格与 SwiftPM 核心包骨架，作为四周迭代的承载基础。

## What Changes

- 新增 `daystride-core` 能力：定义 `HabitUnit`（习惯单元计划）与 `CheckIn`（每日打卡）领域模型，全部遵循 `Codable`、`Sendable`、`Hashable`、`Identifiable`。
- 新增完成度计算纯逻辑：按日历日归属，当日已打卡且属于计划的习惯单元数 / 当日计划单元数；同一单元当日重复打卡只计一次；不属于计划的打卡不计入；无计划返回 `nil`，有计划零打卡返回 `0.0`，结果区间 0 到 1。
- 新增计划校验规则：`subject` 非空（trim 后）、`timeSlot` 非空、`intensity` 在 1 到 3，非法时抛出明确错误类型（`emptySubject` / `emptyTimeSlot` / `invalidIntensity`）。
- 新建 SwiftPM 包：library product `DayStrideCore` 与 test target `DayStrideCoreTests`，使 CI 的 `swift build` / `swift test` 可以验证核心逻辑（red-green：先写 15 条单测再实现）。

## Capabilities

### New Capabilities

- `daystride-core`: 日拱核心领域契约——习惯单元计划、每日打卡、按日历日的完成度计算与计划输入校验，是后续所有功能（打卡拍摄、AI 归类、陪伴对话、周复盘自适应）的行为基础。

### Modified Capabilities

<!-- 本批为全新能力，无现有能力被修改。 -->

## Impact

新增 `Package.swift`、`Sources/DayStrideCore/`（4 个 Swift 文件）、`Tests/DayStrideCoreTests/`（单测）、`openspec/changes/daystride-foundation/`（四件套 + delta）以及本地 OpenSpec 工具（`package.json`，仅用于本机运行 openspec）。不引入外部运行时依赖，不写 UI / 网络 / 模型代码，不建 xcodeproj，不影响任何现有系统。
