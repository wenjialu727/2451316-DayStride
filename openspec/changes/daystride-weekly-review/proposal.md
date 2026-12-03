# Proposal: daystride-weekly-review

## Why

自适应层（`SubjectStat` / `WeeklyReviewComposer` / `PlanAdjuster` / `StreakCalculator`）已交付并单测覆盖，但没有任何生产代码构造 `[SubjectStat]`，也没有页面展示复盘结果。复盘页目前只有一句占位文案，F3「周复盘与自适应」停留在库代码层面。

## What Changes

- 新增 `WeekStatsBuilder`：Core 侧确定性统计构建器，把近 N 天（默认 7 天）的计划与打卡按科目汇总为 `[SubjectStat]`，完成度采用窗口汇总口径，输出排序稳定。
- `AppEnvironment` 新增复盘状态（`weekStats` / `streakDays` / `weeklyReview`）与两个方法：`refreshReview()`、`applySuggestedIntensityToToday()`；`refresh()` 末尾单向调用 `refreshReview()`。
- `ReviewView` 从占位改为真实复盘页：本周标题、连续天数、建议列表、按建议调整今日强度的按钮与说明。

## Impact

- 受影响能力：新增 `daystride-weekly-review`。
- 受影响代码：`Sources/DayStrideCore/Adaptive/WeekStatsBuilder.swift`（新增）、`Tests/DayStrideCoreTests/WeekStatsBuilderTests.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/ReviewView.swift`（修改）。
- 不受影响：既有自适应组件、store 协议与实现、`Package.swift`、`project.yml`、CI 工作流、其余视图。App 仅展示与触发，阈值逻辑仍只在 `WeeklyReviewComposer` 与 `PlanAdjuster` 中。
