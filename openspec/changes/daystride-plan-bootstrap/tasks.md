# Tasks: daystride-plan-bootstrap

## 1. Core：默认计划工厂

- [x] 1.1 新增 `Sources/DayStrideCore/Flow/DefaultPlanFactory.swift`：`defaultSubjects`、`defaultSlots`、`units(subjects:slots:) throws -> [HabitUnit]`
- [x] 1.2 单元数取 `min(slots.count, subjects.count, 3)`，强度按位置 2/2/1
- [x] 1.3 每个单元经 `PlanValidator.validate` 构造；空科目抛 `emptySubject`，空时段抛 `emptyTimeSlot`

## 2. Core：播种服务

- [x] 2.1 新增 `Sources/DayStrideCore/Flow/PlanBootstrapper.swift`：`PlanBootstrapper: Sendable`，`init(plans:calendar:)`，`defaultDayCount = 7`
- [x] 2.2 `bootstrap(from:overwrite:subjects:slots:) -> Int`：从 `startOfDay` 起连续 7 天，`overwrite == false` 时跳过已有非空计划的日期
- [x] 2.3 生成失败整体不写入、返回 0、不抛出

## 3. 单元测试

- [x] 3.1 新增 `Tests/DayStrideCoreTests/DefaultPlanFactoryTests.swift`（7 条）：数量、顺序、强度、短数组截断、空科目、空时段、两次调用一致
- [x] 3.2 新增 `Tests/DayStrideCoreTests/PlanBootstrapperTests.swift`（5 条）：空存储写 7 天、连续日期与起始日、已有 1 天返回 6 且 id 不变、连续两次第二次 0、overwrite 换新 id（7 天）
- [x] 3.3 断言不使用 `accuracy:` 重载；可选值先 `try XCTUnwrap`

## 4. App 接线

- [x] 4.1 `AppEnvironment` 新增 `bootstrapper` 与 `bootstrapDefaultPlan()`
- [x] 4.2 `SettingsView` 新增「计划」分区、说明文案与「生成本周默认计划」按钮

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-plan-bootstrap --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（9 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未验证，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未验证，由 CI `app` job 执行
