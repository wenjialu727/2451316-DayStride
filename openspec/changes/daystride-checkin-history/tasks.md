# Tasks: daystride-checkin-history

## 1. Core：历史整理

- [x] 1.1 新增 `Sources/DayStrideCore/Flow/CheckInHistoryBuilder.swift`：`CheckInHistoryEntry`、`CheckInHistoryDay`、`defaultLimit = 30`、`fallbackSubject = "已删除的计划"`
- [x] 1.2 `build(checkIns:plansByDay:calendar:limit:)`：按天分组、天倒序、组内时间倒序、科目回填、天数上限

## 2. 单元测试

- [x] 2.1 新增 `Tests/DayStrideCoreTests/CheckInHistoryBuilderTests.swift` 五条：空输入、跨天倒序、组内倒序、科目回填与占位、`limit` 只留最近一天

## 3. App：取数与渲染

- [x] 3.1 `AppEnvironment.historyDays(limit:)`：读最近 `limit` 天计划 + `allCheckIns()` + 交给 Core
- [x] 3.2 新增 `App/Views/HistoryView.swift`：按天分组的 `List`、空态、科目 / 文字 / 时间 / 44pt 缩略图、`.task` 一次性加载
- [x] 3.3 `RootView` 在「复盘」之后新增「记录」tab

## 4. 验证

- [x] 4.1 `npx --no-install openspec validate daystride-checkin-history --strict`
- [x] 4.2 `npx --no-install openspec validate --all --strict`（21 passed）
- [ ] 4.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行（预期 199）
- [ ] 4.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 4.5 列表滚动性能、缩略图加载、tab 切换后的刷新时机：需真机确认
