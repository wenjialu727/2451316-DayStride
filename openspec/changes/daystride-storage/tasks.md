# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-storage`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-storage/spec.md` delta（Purpose ≥50 字符，全部 ADDED，5 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-storage --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证写明「存储层不做业务去重」与「streak 断档定义」
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `CheckInStoreTests.swift`：覆盖清单 1（append 后按日查询返回）、2（同 id 抛 duplicateId）、3（不同日不混杂）、4（空 store 按日查询为空）、16（同 habitId 同日两条不同 id 均成功）；验证 5 条用例齐全
- [ ] 2.2 写 JSON 相关用例：覆盖清单 5（落盘后新实例 round-trip 相等，用临时目录 URL）、6（损坏 JSON 加载抛 corruptFile）、15（并发 append 1000 条后 allCheckIns == 1000）；验证 3 条用例齐全
- [ ] 2.3 写 `HabitPlanStoreTests.swift`：覆盖清单 7（计划按日设置后可查询）、8（同日重复设置返回最新一份）；验证 2 条用例齐全
- [ ] 2.4 写 `StreakCalculatorTests.swift`：覆盖清单 9（连续 3 天含终点 = 3）、10（终点日未打卡但前两天连续 = 2）、11（无打卡 = 0）、12（断档一天后重新起算）；验证 4 条用例齐全
- [ ] 2.5 写 `WeeklySummaryCalculatorTests.swift`：覆盖清单 13（7 天逐日完成度含 nil 日）、14（有计划日数与已打卡数正确）；验证 2 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `StoreError.swift`（enum: Error, Equatable, Sendable，含 duplicateId / corruptFile / ioFailure）；验证 case 与 spec 一致
- [ ] 3.2 实现 `CheckInStore.swift`（协议）与 `InMemoryCheckInStore.swift`（final class + NSLock，@unchecked Sendable）；验证 append 判重 / 按日查询 / allCheckIns
- [ ] 3.3 实现 `JSONFileCheckInStore.swift`（throwing init 加载，文件缺失为空、损坏抛 corruptFile，写全量覆写，锁保护）；验证 round-trip 与并发
- [ ] 3.4 实现 `HabitPlanStore.swift`（协议）与 `InMemoryHabitPlanStore.swift`（按 id 去重保留最后出现、同日覆盖）；验证 setPlan / plan
- [ ] 3.5 实现 `JSONFileHabitPlanStore.swift`（同 JSON 口径落盘计划）；验证 round-trip
- [ ] 3.6 实现 `StreakCalculator.swift`（往回数连续有打卡日，终点无打卡从其前一天起，无打卡 0）；验证覆盖 spec 全部 scenario
- [ ] 3.7 实现 `WeeklySummaryCalculator.swift` 与 `WeeklySummary`（逐日复用 CompletionCalculator，汇总 plannedDayCount / totalCheckedInUnitCount，Codable）；验证覆盖 spec 全部 scenario

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-storage --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对本批全部新增 .swift 文件逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 用 `git diff --stat` 自查改动范围只含允许清单；声明本机无 Swift 工具链未本地编译验证，构建与单测由助手 CI 执行；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
