# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-adaptive`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-adaptive/spec.md` delta（Purpose ≥50 字符，全部 ADDED，3 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-adaptive --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks）；验证写明「确定性阈值」「只动 intensity 保持 id 稳定」两条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `WeeklyReviewComposerTests.swift`：覆盖清单 1（<0.5 → reduce）、2a（0.5 → reroute）、2b（0.79 → reroute）、3（0.8 且计划 3 → increase）、4（0.9 且计划 2 → keepSteady）、5（streak 7 追加全局且 subject nil）、6（streak 6 无全局）、7（截断后含全局）、8（空输入 headline 非空且建议为空）、9（headline 科目数等于去重数）；验证 10 条用例齐全
- [ ] 2.2 写 `PlanAdjusterTests.swift`：覆盖清单 10（低完成度减 1）、11（高完成度加 1）、12（intensity 1 保持）、13（intensity 3 保持）、14（无统计单元原样保留且顺序不变）；验证 5 条用例齐全
- [ ] 2.3 写 `WeeklyReviewTests.swift`：覆盖清单 15（WeeklyReview 与 ReviewSuggestion Codable 往返相等）；验证 1 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `SubjectStat.swift`（public struct，Codable/Sendable/Equatable，4 字段）；验证字段与 spec 一致
- [ ] 3.2 实现 `ReviewSuggestion.swift`（SuggestionKind 五 case、ReviewSuggestion）与 `WeeklyReview.swift`；验证枚举 case 与字段与 spec 一致
- [ ] 3.3 实现 `WeeklyReviewComposer.swift`（四级阈值、全局建议、稳定截断、空输入 headline）；验证覆盖 spec 全部 scenario
- [ ] 3.4 实现 `PlanAdjuster.swift`（只改 intensity、±1 夹在 1...3、无统计原样保留、顺序不变）；验证覆盖 spec 全部 scenario

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-adaptive --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对本批全部新增 .swift 文件先剥离字符串字面量与注释、再逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 自查本批无异步代码（无 `async`、无 async 上下文中的 NSLock 调用）；用 `git diff --stat` 自查改动范围只含允许清单；声明本机无 Swift 工具链未本地编译验证；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
