# Design

## Context

参见 `proposal.md` — Why。当前仓库仅有骨架文件，无源码。开发机为 Windows，无 Swift / Xcode 工具链，所有编译与测试在 GitHub Actions（`xcode-27` runner）执行；本机仅运行 npm / npx / openspec / git。本批是规划中 C2（工程骨架）与 C3（数据模型 + Core 逻辑）合并落地的第一笔，先把核心领域模型与完成度纯逻辑做成可在 CI 脱离模拟器验证的 SwiftPM 包。

## Goals / Non-Goals

**Goals:**

- 建立可编译、可单测的 SwiftPM 包 `DayStrideCore`，CI 的 `swift build` / `swift test` 能验证核心逻辑。
- 固化 `HabitUnit`、`CheckIn` 领域模型与完成度计算、计划校验的行为契约（OpenSpec `daystride-core` delta 全部 ADDED）。
- 核心逻辑与 UI / 网络 / 模型解耦：纯值类型 + 纯函数，未来 UI 层与测试层都能直接 import。

**Non-Goals:**

- 不写 SwiftUI / UIKit，不建 xcodeproj（后续批次 C6 及之后）。
- 不写网络、不引入 MLX / CoreML 或任何模型依赖。
- 不做真实持久化（本批仅值类型与纯逻辑，无 Repository）。
- 不归档到 `openspec/specs/` 主干（本批只落 change，不动主干）。

## Decisions

1. **SwiftPM 包结构：`DayStrideCore`（library）+ `DayStrideCoreTests`（testTarget）**
   - 选择理由：领域逻辑进入可单测的 SwiftPM target，CI 在 macOS runner 上 `swift test` 即可验证，不依赖 Xcode 工程与模拟器。
   - 备选：把模型直接写进未来的 app target——会导致核心逻辑无法在 CI 上脱离模拟器单测，排除。
   - 目录布局：`Sources/DayStrideCore/Models/`（HabitUnit、CheckIn）与 `Sources/DayStrideCore/Logic/`（CompletionCalculator、PlanValidator），`Tests/DayStrideCoreTests/` 按被测类型命名测试文件。

2. **平台与工具链**
   - `Package.swift` 声明 `platforms: [.macOS(.v14), .iOS(.v17)]`，`swift-tools-version: 6.0`，对齐 WordPick 与课程基线；所有类型 `public`，便于未来 app target 与测试层 import。

3. **模型为值类型，全部 public**
   - `HabitUnit` 与 `CheckIn` 声明为 `struct`，遵循 `Codable`、`Sendable`、`Hashable`、`Identifiable`；`Hashable` 以成员综合实现，`Identifiable` 以 `id` 为身份。`CheckIn.photoReference` 与 `category` 为可选 `String`，`photoReference` 本批仅存文件名引用，不落文件。

4. **完成度按日历日归属，用 `Calendar.current` 比较**
   - 比较两个 `Date` 是否属于同一日历日，使用 `Calendar.current.isDate(_:inSameDayAs:)`，避免手动按 86400 秒切分带来的夏令时 / 跨时区误差。
   - 算法：先取当日计划单元的 `id` 集合；过滤出当日（与待评估日同日历日）且 `habitId` 在计划集合中的打卡；按 `habitId` 去重计数；完成度 = 去重计数 / 计划数。计划数为 0 返回 `nil`。
   - 备选：用时间戳差小于 24 小时判断——会在跨日临界点出错，排除。

5. **计划校验抛出枚举错误**
   - 定义 `public enum ValidationError: Error`，cases 为 `emptySubject`、`emptyTimeSlot`、`invalidIntensity`；`subject` 校验前先 `trimmingCharacters(in: .whitespacesAndNewlines)`。
   - `PlanValidator` 提供一个 throwing 的校验入口，输入原始字段，非法即抛对应错误，全部合法返回 `Void`（或返回构造好的 `HabitUnit`——本批选返回 `HabitUnit`，便于调用方一步拿到合法实例）。

6. **red-green：先写测试再实现**
   - 按任务要求先落 15 条单测（red），再实现模型与逻辑使测试通过（green）。本机无法执行 `swift test`，由 CI 验证；本机只做 openspec validate 与花括号 / 圆括号配平自查。

## Risks / Trade-offs

- **Windows 无法本地编译** → 全部依赖 CI；`Package.swift` 目标路径与源码目录必须在提交前逐条核对，避免 CI 才发现引用错误。
- **`Calendar.current` 依赖用户当前日历 / 时区** → 测试用固定 `Date` 构造并显式比较同日历日，避免断言依赖运行机器时区；跨月边界用例（12/31 vs 1/1）专门覆盖。
- **`Hashable` 综合实现** → 以所有存储属性参与哈希；若未来某属性改为引用类型需重新评估 `Sendable`，本批全为值类型无此风险。
- **纯逻辑无持久化** → 演示时重启数据丢失；本批可接受，真实 Repository 留到后续批次。
