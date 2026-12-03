# Tasks: daystride-weekly-review

## 1. Core：窗口统计构建器

- [x] 1.1 新增 `Sources/DayStrideCore/Adaptive/WeekStatsBuilder.swift`：`defaultWindowDays = 7`
- [x] 1.2 `subjectStats(plans:checkIns:endingOn:windowDays:calendar:) -> [SubjectStat]`：按日历日回溯窗口，跳过无计划日
- [x] 1.3 按科目累计计划单元数与「当日有相同 habitId 打卡」的单元数（同日重复打卡只算一次，计划外打卡不计入）
- [x] 1.4 `completionRate` 用窗口汇总口径；输出按完成度升序 + 科目升序；空窗口或 `windowDays <= 0` 返回 `[]`

## 2. 单元测试

- [x] 2.1 新增 `Tests/DayStrideCoreTests/WeekStatsBuilderTests.swift`（8 条）：空输入、单日部分完成、跨日累计、同日重复打卡、计划外打卡、窗口边界、排序、汇总口径
- [x] 2.2 使用 `InMemoryHabitPlanStore` + `InMemoryCheckInStore`，日历固定 `Asia/Shanghai`
- [x] 2.3 可选值先 `try XCTUnwrap`，`accuracy:` 只作用于已解包的非可选 `Double`

## 3. App 接线

- [x] 3.1 `AppEnvironment` 新增 `weekStats` / `streakDays` / `weeklyReview`，`refresh()` 末尾调用 `refreshReview()`
- [x] 3.2 `AppEnvironment` 新增 `refreshReview()`（不写 `startupNotice`）与 `applySuggestedIntensityToToday()`
- [x] 3.3 `ReviewView` 改为真实复盘页：本周标题 + 连续天数、建议列表、调整按钮与说明

## 4. 验证

- [x] 4.1 `npx --no-install openspec validate daystride-weekly-review --strict`
- [x] 4.2 `npx --no-install openspec validate --all --strict`（10 passed）
- [ ] 4.3 `swift test`：本机 Windows 无 Swift 工具链，未验证，由 CI `swiftpm` job 执行
- [ ] 4.4 `xcodebuild`：本机无 Xcode，未验证，由 CI `app` job 执行
