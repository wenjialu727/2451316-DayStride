# Design: daystride-checkin-history

## Context

`CheckIn` 是不可变记录（`habitId`、`date`、`text`、`photoReference`、`category`），`CheckInStore` 提供 `allCheckIns()`，`HabitPlanStore.plan(forDay:calendar:)` 可按天取计划。今日页已有「`photoData(for:)` → `UIImage(data:)` → 44pt 圆角」的缩略图写法。

## Decisions

### 1. 分组排序放 Core 纯函数

日期归一（`calendar.startOfDay(for:)`）与双重倒序（天、组内时间）都在 `CheckInHistoryBuilder.build` 里完成，App 只传数据进去。

理由：跨时区归组是最容易出错的一处——用 `Date` 直接字典键控会把同一日历日的两条记录分成两组；排序方向写反在 UI 上只表现为「顺序怪」，很难在评审时被发现。这两件事都能用 5 条单测锁死，放 App 层就只能靠看屏幕。

### 2. 科目在 Core 按当天计划回填，并给「已删除的计划」占位

`build` 接收 `plansByDay: [Date: [HabitUnit]]`，用 `units.first { $0.id == checkIn.habitId }?.subject` 取科目，取不到用 `fallbackSubject`。

理由：打卡是不可变记录，只存 `habitId`；计划会被用户编辑或覆盖（默认计划生成、复盘调强度、计划编辑器都能改）。历史页要显示「当时那条是哪一科」，就只能拿当天的计划反查。计划被改到不存在的单元，占位文案明确告诉用户「这条记录对应的计划已经不在了」，比显示空字符串或 UUID 可读。

### 3. 上限用「天」而不是「条」

`defaultLimit = 30`，`groups.keys.sorted(by: >).prefix(limit)`。

理由：按条限流会让某天密集打卡（一天十几次）挤掉更早的日子，用户看到的是「只剩上周三」这种不均衡的结果。按天限流保证「最近 30 天里有记录的每一天都在」，语义与用户的预期一致。

### 4. 缩略图沿用今日页同步读盘写法

`row(for:)` 里 `photoData(for:)` → `UIImage(data:)` → 44pt 圆角，与今日页完全一致。

理由：两处缩略图应当同尺寸同圆角，写法一致才能保证视觉一致。缓存（`NSCache` 或预解码）是独立优化，放在这里会让本批多一个状态源和一套失效逻辑，留待后续批次。代价是滚动时每次 body 重算都同步读盘。

## Risks

- 同步读盘在记录多时可能卡顿：每条有照片的行每帧都读一次文件，30 天 × 每天多条会放大成几十次 IO。
- `plansByDay` 只回溯 `limit` 天（默认 30），30 天以前的打卡一律显示「已删除的计划」，即使那天的计划仍在存储里。
- `AppEnvironment.historyDays` 用 `Calendar.current`，而写入路径（`setPlan` 两参版本）也用 `.current`；若将来某处改成显式时区，归组会与写入不一致，同一日历日可能被切成两段。
