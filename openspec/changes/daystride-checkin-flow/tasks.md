# Tasks

## 1. OpenSpec 规格

- [ ] 1.1 编写 `proposal.md`（Why / What Changes / Capabilities / Impact），声明新增能力 `daystride-checkin-flow`；验证能力名与 delta 路径一致
- [ ] 1.2 编写 `specs/daystride-checkin-flow/spec.md` delta（Purpose ≥50 字符，全部 ADDED，4 条 requirement 各带 `#### Scenario`）；验证 `npx --no-install openspec validate daystride-checkin-flow --strict` 通过
- [ ] 1.3 编写 `design.md`（Context / Goals-NonGoals / Decisions / Risks），写明幂等放服务层、回滚覆盖原错误的取舍、子协议叠加写能力、overview 只投影四条口径
- [ ] 1.4 编写 `tasks.md`（本清单）；验证所有任务带复选框且含验证方式

## 2. 单测（red：先写测试）

- [ ] 2.1 写 `CheckInServiceTests.swift`（FilePhotoStore 临时目录 + 既有内存存储）：覆盖清单 1（无照片）、2（带照片可读回）、3（同日幂等）、4（同日不同 habitId）、5（不同天各自照片）、11（无计划空数组）、12（有计划未打卡）、13（部分打卡顺序一致）、14（recordCount 3/2）；验证 9 条用例齐全
- [ ] 2.2 写 `CheckInServiceSafetyTests.swift`（内置抛错存储与可变存储桩）：覆盖清单 6（带照片回滚）、7（无照片无残留）、8（undo 删记录与照片）、9（undo 无打卡返回 false）、10（照片已外部删除仍返回 true）；验证 5 条用例齐全

## 3. 实现（green：使测试通过）

- [ ] 3.1 实现 `CheckInDraft.swift`、`CheckInResult.swift`、`TodayOverviewItem.swift`（含 `isCheckedIn` 计算属性）；验证字段与 spec 一致
- [ ] 3.2 实现 `CheckInService.swift`：`MutableCheckInStore` 子协议、`record`（先查后写 + 照片回滚）、`undo`、`overview`、`recordCount`；验证覆盖 spec 全部 scenario

## 4. 自查与收尾

- [ ] 4.1 运行 `npx --no-install openspec validate daystride-checkin-flow --strict` 与 `--all --strict` 并贴原始输出；若报错按报错修改后重跑
- [ ] 4.2 对新增 .swift 文件先剥离字符串字面量与注释、再逐文件做花括号 / 圆括号配平自查；写明检查方式与结果
- [ ] 4.3 grep 新增 Sources 与 Tests 的 `async` / `NSLock` / `lock.lock`，确认本批无异步无锁；grep `import UIKit|import SwiftUI|import Vision` 确认无命中；确认 `git diff Package.swift` 为空
- [ ] 4.4 用 `git diff --stat` 自查改动范围只含允许清单；声明本机无 Swift 工具链未本地编译验证；精确 `git add` 本批允许文件并本地提交（不推送、不触发或等待 CI）
