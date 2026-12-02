# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 初始化 OpenSpec（`openspec init`）并写好 `openspec/config.yaml` 项目上下文；验证 `openspec/changes/daystride-foundation/` 四件套与 `specs/daystride-core/spec.md` delta 全部就位
- [ ] 1.2 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-core`；验证能力名与 delta 路径一致
- [ ] 1.3 编写 `specs/daystride-core/spec.md` delta（Purpose ≥50 字符，全部 ADDED，4 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-foundation --strict` 通过
- [ ] 1.4 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证覆盖包结构、日历日归属、校验错误类型三项关键决策
- [ ] 1.5 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. SwiftPM 包骨架（red：先写测试）

- [ ] 2.1 创建 `Package.swift`（swift-tools-version 6.0，平台 iOS 17 / macOS 14，library `DayStrideCore`，testTarget `DayStrideCoreTests` 依赖前者）；验证 target 路径与目录一一对应
- [ ] 2.2 先写 `Tests/DayStrideCoreTests/HabitUnitTests.swift` 与 `CheckInTests.swift`：覆盖字段存取、Codable 往返、同 id 在 Set 中去重；验证共覆盖测试清单 13、14
- [ ] 2.3 先写 `Tests/DayStrideCoreTests/CompletionCalculatorTests.swift`：覆盖清单 1–7、15（全部完成=1.0、2 计划 1 打卡=0.5、零打卡=0.0、无计划=nil、跨日不计、重复打卡计一次、非计划 habitId 不计、跨月边界）；验证 8 条用例齐全
- [ ] 2.4 先写 `Tests/DayStrideCoreTests/PlanValidatorTests.swift`：覆盖清单 8–12（空 subject、全空格 subject、空 timeSlot、intensity 0、intensity 4 各自抛对应错误）；验证 5 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `Sources/DayStrideCore/Models/HabitUnit.swift`（struct，public，字段 id/subject/timeSlot/intensity，遵循 Codable/Sendable/Hashable/Identifiable）；验证字段与 spec 一致
- [ ] 3.2 实现 `Sources/DayStrideCore/Models/CheckIn.swift`（struct，public，字段 id/habitId/date/text/photoReference?/category?，遵循 Codable/Sendable/Hashable/Identifiable）；验证字段与 spec 一致
- [ ] 3.3 实现 `Sources/DayStrideCore/Logic/CompletionCalculator.swift`（按日历日归属、去重、非计划排除、无计划 nil、结果 0–1）；验证逻辑覆盖 spec 全部 scenario
- [ ] 3.4 实现 `Sources/DayStrideCore/Logic/PlanValidator.swift` 与 `ValidationError` 枚举（emptySubject/emptyTimeSlot/invalidIntensity，subject trim 后判空）；验证错误类型与 spec 一致

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-foundation --strict` 并贴原始输出；验证通过，若报错按报错修改后重跑
- [ ] 4.2 对全部 .swift 文件逐文件做花括号与圆括号配平自查；写明检查方式与结果
- [ ] 4.3 声明：本机为 Windows 无 Swift 工具链，`swift build` / `swift test` 未本地验证，构建与单测由助手 CI 执行；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
