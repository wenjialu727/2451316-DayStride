# Design

## Context

参见 `proposal.md` — Why。`daystride-foundation` 已提供 `HabitUnit`、`CheckIn`（均 `Codable`/`Sendable`/`Hashable`/`Identifiable`，身份按 `id`）与 `CompletionCalculator.completionRate(forDay:plannedUnits:checkIns:calendar:)`。本批在其之上加存储与统计，但不复制完成度去重逻辑。开发机为 Windows，无 Swift 工具链；编译 / 测试在 GitHub Actions（`xcode-27` runner）执行。

## Goals / Non-Goals

**Goals:**

- 打卡与计划各一套可替换存储：协议 + 内存实现 + JSON 文件实现，调用方只依赖协议。
- 连续打卡天数（streak）与周完成度汇总两个纯统计逻辑，复用 `CompletionCalculator`。
- 全部纯 Foundation，不依赖 UI / UIKit / SwiftUI，可在 CI 脱离模拟器单测。
- JSON 实现线程安全（锁保护），支持并发调用。

**Non-Goals:**

- 不做真实数据库 / CloudKit，JSON 文件仅为本批可测的持久化形态（后续批次可换实现，协议不变）。
- 不写 UI、不建 xcodeproj、不写网络与模型代码。
- 存储层不做业务去重（去重属于 `CompletionCalculator`）。
- 不归档到 `openspec/specs/` 主干，不修改上一批任何已验收文件。

## Decisions

1. **同步协议 + `final class` + `NSLock`，而非 actor/async**
   - 选择理由：本批接口（`append` / `checkIns` / `setPlan` / `plan` / `allCheckIns`）都是轻量同步操作，调用方（未来 SwiftUI ViewModel 或测试）不需要 `async` 上下文；用 `NSLock` 保护即可满足并发安全，且与「同步 API」的测试写法一致。
   - 备选：用 `actor` 实现 `Sendable`——会强制全部方法 `async`，传染到调用层，本批不需要，排除。
   - Swift 6 严格并发：含可变状态与 `NSLock` 的 `final class` 声明为 `@unchecked Sendable`，由锁保证线程安全（标准模式）。

2. **`CheckInStore` / `HabitPlanStore` 为 `Sendable` 协议**
   - 方法签名：`append(_:) throws`、`checkIns(onDay:calendar:) -> [CheckIn]`、`allCheckIns() -> [CheckIn]`；`setPlan(_:forDay:)`、`plan(forDay:calendar:) -> [HabitUnit]?`。
   - `calendar` 形参在协议中显式声明，另在协议扩展提供默认 `.current` 的便利重载，兼顾默认口径与可注入测试。

3. **存储层不做业务去重**
   - `append` 仅按 `id` 判重（重复 id 抛 `duplicateId`），同一 `habitId` 同日的不同 id 打卡全部保留；去重是 `CompletionCalculator` 的口径，本批不复制。
   - `setPlan` 对传入数组按 `id` 去重（保留最后出现的一份），避免调用方传入重复单元造成计划冗余；同日重复 `setPlan` 直接覆盖。

4. **计划按日历日键控**
   - 内部以「该日 startOfDay」为键存 `[Date: [HabitUnit]]`，查询时用传入 `calendar` 把查询日归一到 startOfDay 后匹配。测试用一致日历（当前或固定 gregorian）即一致。

5. **JSON 文件实现的加载与错误**
   - `init(fileURL:)` 为 throwing：文件不存在 → 空（不抛）；存在但 JSON 解析失败 → 抛 `StoreError.corruptFile`。读盘错误归为 `corruptFile` 或 `ioFailure`（本批解析失败优先 `corruptFile`）。
   - 每次写全量覆写：`append` / `setPlan` 先改内存，再整体 `encode` 写回文件；写失败抛 `ioFailure`。
   - `Date` 键的字典与 `[CheckIn]` 均依赖 `Codable`，`JSONEncoder` 默认编码即可 round-trip。

6. **Streak 口径**
   - 先把所有打卡归一到「有打卡的日历日」集合（startOfDay）。从 `endDate` 起：若 `endDate` 当日无打卡，则游标先退一天；之后逐天往回数，遇到无打卡日即停。无任何打卡返回 0。
   - 「断档」定义：一个日历日没有任何打卡记录（与完成度无关，只要有任意一条打卡即算当日连续）。

7. **WeeklySummary 复用 CompletionCalculator**
   - 对周内每一天，用 `plan(forDay:)` 等价的当日计划（调用方传入 `plansByDay`）调用 `CompletionCalculator.completionRate`；无计划日填 `nil`。
   - 汇总：`plannedDayCount` = 有计划且非空的日数；`totalCheckedInUnitCount` = 各计划日「属于计划且当日打卡的去重 habitId 数」之和。输出 `public struct WeeklySummary: Codable, Sendable, Equatable`。

## Risks / Trade-offs

- **Windows 无法本地编译** → 全部依赖 CI；API 签名与目录注册必须在提交前逐条核对。
- **`@unchecked Sendable` 依赖人工保证** → 所有可变访问都经 `NSLock`，测试用 `DispatchQueue.concurrentPerform` 1000 次并发 append 验证不丢数据。
- **JSON 全量覆写的性能** → 数据量小时可接受；后续若数据增长可换增量或数据库实现，协议不变。
- **日历与时区** → 测试注入固定 gregorian 日历并构造固定 `DateComponents`，避免断言依赖运行机器时区。
