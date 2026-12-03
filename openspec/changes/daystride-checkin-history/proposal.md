# Proposal: daystride-checkin-history

## Why

App 现在只有今日一屏与周复盘的几个数字：用户看不到前天做了什么、上周的打卡文字，照片也无法回看。演示时无法证明「连续多天执行」这件事，只能靠口头描述。加一个只读的历史页，把每一天的实际记录摊开。

## What Changes

- Core 新增 `CheckInHistoryBuilder`：把打卡按日历日分组、组内按时间倒序、按当天计划把 `habitId` 回填成科目（找不到时用「已删除的计划」占位），并按「天」限制回溯上限。
- `AppEnvironment` 新增 `historyDays(limit:)`：先把最近 `limit` 天的计划读成 `[Date: [HabitUnit]]`，再交给 Core 整理。
- 新增 `HistoryView`：按天分组的 `List`，每行显示科目、文字、时间与 44pt 照片缩略图。
- `RootView` 在「复盘」之后新增「记录」tab（`clock.arrow.circlepath`）。

## Impact

- 受影响能力：新增 `daystride-checkin-history`。
- 受影响代码：`Sources/DayStrideCore/Flow/CheckInHistoryBuilder.swift`、`Tests/DayStrideCoreTests/CheckInHistoryBuilderTests.swift`、`App/Views/HistoryView.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/RootView.swift`（修改）。
- 范围：只读列表。不做筛选、搜索、删除记录、分页、缩略图缓存。
- 不受影响：`CheckIn` 字段与存储格式、`Models/**`、`Storage/**`、其余 Core 目录、`TodayView` 与其它视图、`Package.swift`、`project.yml`、CI 工作流。
