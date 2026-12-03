# Proposal: daystride-plan-editor

## Why

今日计划目前的唯一来源是「生成本周默认计划」：固定的 2/2/1 三条（数学 / 英语 / 专业课）。用户无法写入自己的科目，演示时也体现不出「按个人备考安排打卡」这件事——每个用户看到的计划完全一样。

## What Changes

- Core 新增 `PlanEditing`：科目与时段清洗、强度夹取、按 id 增删的纯函数。
- `AppEnvironment` 新增 `addTodayUnit(subject:timeSlot:intensity:)` 与 `removeTodayUnit(id:)`，都走「读今日计划 → 改 → setPlan → refresh」这一条既有路径。
- 新增 `PlanEditorSheet`：列出今日单元并可删除，同时可新增一条（科目 / 时段 / 强度）。
- 今日页「今日计划」段落加「编辑」入口，打开编辑器。

## Impact

- 受影响能力：新增 `daystride-plan-editor`。
- 受影响代码：`Sources/DayStrideCore/Logic/PlanEditing.swift`、`Tests/DayStrideCoreTests/PlanEditingTests.swift`、`App/Views/PlanEditorSheet.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/TodayView.swift`（修改）。
- 范围：只做今日单元的增删。不做周计划批量编辑、不做拖拽排序、不做时段枚举选择器、不做模板库。
- 不受影响：`HabitUnit` 字段与初始化签名、`Storage/**`、其它 Core 目录、其余视图、`Package.swift`、`project.yml`、CI 工作流。
