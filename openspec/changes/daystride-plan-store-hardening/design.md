# Design: daystride-plan-store-hardening

## Context

`HabitPlanStore` 被 `PlanBootstrapper`、`CheckInService`、`AppEnvironment` 与多个测试桩实现或依赖；`Tests/DayStrideCoreTests/PlanBootstrapperTests.swift` 里的 `RecordingPlanStore` 只实现了两参 `setPlan`，本批不允许改它。

## Decisions

### 1. 两参要求保留，三参要求带默认实现

协议现在有三条要求：`setPlan(_:forDay:)`、`setPlan(_:forDay:calendar:)`、`plan(forDay:calendar:)`；extension 给三参 `setPlan` 提供默认实现（转发回两参），给单参 `plan` 提供默认实现（传 `.current`）。

理由：`RecordingPlanStore` 只实现两参，只要三参有默认实现就仍然满足协议。反过来，如果三参只写在 extension 里而不作为要求，通过 `any HabitPlanStore` 调用会**静态派发**到默认实现，真实实现的 calendar 逻辑被静默绕过——这类 bug 不报错、只错数据，所以三参必须是协议要求。

两个真实实现都把两参写成转发、三参才是真逻辑，避免两套归一逻辑漂移。

### 2. 键统一由调用方 calendar 归一

写入 `calendar.startOfDay(for: day)`，查询 `calendar.isDate($0.date/inSameDayAs: day)`，键与判定用同一个 calendar。

理由：原实现写入固定用 `Calendar.current`、查询用传入值，只要调用方传了非当前时区的 calendar 就会错位。现在两侧都服同一个 calendar，时区一致时必然命中。协议默认实现仍用 `.current`，保持既有调用点的行为不变。

### 3. 落盘改 `[PlanEntry]`，同时能回读旧字典

`PlanEntry { date, units }` 编码成 `[{"date": …, "units": […]}]`。`init` 先试新格式，失败再试 `[Date: [HabitUnit]]` 并摊平。

理由：对象数组可读、字段可演进（加字段不影响旧解码），而字典编码在 JSON 里是交替的键值数组，既难读也无法加字段。兼容旧格式保证已装 App 的用户升级后不丢计划；`corruptFile` 只在两种格式都解析失败时抛出。

### 4. 同日覆写走原位替换，保证顺序稳定

`setPlan` 命中同日条目时替换该位置的 `PlanEntry`，否则 append。

理由：字典实现天然无序，数组实现一旦用「删旧再 append」会让同一份数据在多次保存后顺序漂移，落盘 diff 噪声大、回读顺序也不可预期。原位替换让条目位置只由首次写入决定。

## Risks

- 旧字典格式摊平后顺序是字典遍历顺序，因此在 `decodeEntries` 里按 `date` 升序排一次；新格式不做排序，保持写入顺序。
- `setPlan` 仍用 `try? persistLocked()` 吞掉写盘错误，磁盘满或权限问题时用户不会被告知，数据只存在内存里直到下次成功写入。本批明确保留该语义，留待后续批次改为可上报的错误。
- App 层若在不同调用点传不同 calendar（例如某处传 UTC、某处传 `.current`），仍可能读不到同一天。本批只保证「同一个 calendar 内自洽」，统一 calendar 需要 App 层收敛，不在本批范围。
