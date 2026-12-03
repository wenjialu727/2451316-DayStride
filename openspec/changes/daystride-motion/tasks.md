# Tasks: daystride-motion

## 1. Core：平台中立模型

- [x] 1.1 `Sources/DayStrideCore/Motion/MotionSnapshot.swift`：`MotionActivityKind`（六 case + 中文 `label`）、`MotionSnapshot`
- [x] 1.2 `Sources/DayStrideCore/Motion/MotionSummarizer.swift`：`MotionSummary`、`dailyStepGoal = 6000`、`encourageThreshold = 3000`、`summarize(_:)`
- [x] 1.3 `Sources/DayStrideCore/Motion/MotionProviding.swift`：`todaySnapshot() async -> MotionSnapshot?`

## 2. App：CoreMotion 实现

- [x] 2.1 `App/Motion/CoreMotionProvider.swift`：`CMPedometer` 查今日零点至现在步数
- [x] 2.2 `CMMotionActivityManager` 查最近一小时活动，取最后一条
- [x] 2.3 两个可用性判断各自守卫；两条查询皆为 nil 时返回 nil；每个 continuation 恰好 resume 一次，回调内不加锁

## 3. App：接线

- [x] 3.1 `AppEnvironment` 新增 `motion`、`motionSummary`、`loadMotion()`
- [x] 3.2 `TodayView` 新增「今日活动」分区与 `.task`，保留 `.onAppear`
- [x] 3.3 `project.yml` 增加 `NSMotionUsageDescription`

## 4. 单元测试

- [x] 4.1 `Tests/DayStrideCoreTests/MotionSummarizerTests.swift` 九个用例：0、2999、3000、5999、6000、-5、步行、静坐、标签映射

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-motion --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（13 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 真机步数与活动查询：模拟器只走 nil 降级路径，需真机人工确认
