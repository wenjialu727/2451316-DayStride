# Proposal: daystride-ui-screenshots

## Why

仓库与 CI 从未产出过界面截图：答辩与文档只能用文字描述「今日页有三条计划」「记录页能看大图」，评审无法直观验收。同时，UI 测试要能跑，就必须有一个确定性起点——否则截图里的计划与打卡取决于模拟器上一次运行残留的数据，每次跑出来都不一样。

## What Changes

- `project.yml` 新增 `DayStrideUITests` target（`bundle.ui-testing`，依赖 `DayStride`），不改既有 target。
- 新增 `UITests/DayStrideFlowScreenshots.swift`：一条端到端旅程用例，覆盖今日、计划编辑、打卡、记录、记录详情、复盘、陪伴、设置共 14 个状态，每个状态以 `XCTAttachment(.keepAlways)` 附加截图。
- `AppEnvironment` 支持两个启动参数：`--uitest-reset`（改用内存存储，干净起点）、`--uitest-seed-plan`（给今天预置三条计划）。
- 五个视图追加 `accessibilityIdentifier`（今日页 3 个、计划编辑 3 个、打卡表单 2 个、陪伴 2 个），供用例稳定定位控件。

## Impact

- 受影响能力：新增 `daystride-ui-screenshots`。
- 受影响代码：`project.yml`、`UITests/DayStrideFlowScreenshots.swift`（新增）、`App/AppEnvironment.swift`、`App/Views/TodayView.swift`、`App/Views/PlanEditorSheet.swift`、`App/Views/CheckInSheet.swift`、`App/Views/CompanionView.swift`。
- 范围：截图与确定性起点。不做像素级视觉回归、不做性能度量、不引入第三方依赖。
- 不受影响：`Sources/DayStrideCore/**`、`Tests/**`、`DayStride` target 的设置与 bundle id、部署目标、既有文案与交互顺序、CI 工作流（由助手改）。
- 覆盖不到：AR 环（模拟器无 ARKit 会话）、相机采集（模拟器无相机）、真人照片的场景分类与 OCR（系统选片器不可自动化）、CoreMotion 计步与活动识别（模拟器无计步）。这四项只能真机验证，不出现在截图里。
