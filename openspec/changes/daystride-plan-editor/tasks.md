# Tasks: daystride-plan-editor

## 1. Core：编辑规则

- [x] 1.1 新增 `Sources/DayStrideCore/Logic/PlanEditing.swift`：`maxSubjectLength = 12`、`maxTimeSlotLength = 8`、`defaultIntensity = 30`、`intensityRange = 10...180`、`defaultTimeSlot = "今天"`
- [x] 1.2 `sanitizedSubject` / `sanitizedTimeSlot` / `clampedIntensity` / `upserting` / `removing`

## 2. 单元测试

- [x] 2.1 新增 `Tests/DayStrideCoreTests/PlanEditingTests.swift` 六条：科目去空白与空值、超长截断、时段回落、强度夹取、同 id 覆盖、按 id 移除

## 3. App：环境方法

- [x] 3.1 `AppEnvironment.addTodayUnit(subject:timeSlot:intensity:)`：科目空则提示不写；否则清洗 + 夹取 + `upserting` + `setPlan` + `refresh`
- [x] 3.2 `AppEnvironment.removeTodayUnit(id:)`：读今日计划、`removing`、`setPlan`、`refresh`

## 4. App：编辑器与入口

- [x] 4.1 新增 `App/Views/PlanEditorSheet.swift`：今日已有 + 新增一条 + 完成按钮
- [x] 4.2 `TodayView` 第四段改为带 header 的 `Section`，标题右侧加「编辑」
- [x] 4.3 `TodayView` 新增 `showPlanEditor` 与第三个 `.sheet`

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-plan-editor --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（20 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行（预期 194）
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 键盘顶起表单、Stepper 手感、删除后列表刷新：需真机确认
