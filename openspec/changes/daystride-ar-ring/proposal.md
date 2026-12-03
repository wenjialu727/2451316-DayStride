# Proposal: daystride-ar-ring

## Why

课程要求里 a 项是 AR（ARKit），当前 App 完全没有 AR 能力。同时「本周计划完成情况」现在只是复盘页上的一行文字与若干数字，抽象程度高、感知弱。把一周的完成度做成一个可以放到桌面上的实体圆环，既满足课程要求，也让「这周做了多少」从读数变成可见的实物。

## What Changes

- Core 新增 `RingSegment` / `RingGeometry`：按计划单元数等分圆周、计算扇区起止比例与整体完成度，纯几何、无 AR 框架符号。
- App 新增 `WeeklyRingARView` + `ARRingContainer`（`UIViewRepresentable`）：`ARWorldTrackingConfiguration` 开水平平面检测，`AnchorEntity(plane: .horizontal, minimumBounds:)` 自动落地，按扇区生成一圈 `ModelEntity` 方块，已填蓝色、未填半透明灰。
- 今日页新增「本周进度（AR）」分区与入口按钮，无计划时禁用。
- `project.yml` 的相机用途文案补充 AR 说明。

## Impact

- 受影响能力：新增 `daystride-ar-ring`。
- 受影响代码：`Sources/DayStrideCore/AR/RingGeometry.swift`、`Tests/DayStrideCoreTests/RingGeometryTests.swift`、`App/AR/WeeklyRingARView.swift`（新增）、`App/Views/TodayView.swift`、`project.yml`（修改）。
- 范围：只做「查看周进度」的展示层。不做 AR 打卡、不做 3D 文字、不做多人共享或持久化锚点。
- 不受影响：`AppEnvironment`、其余视图、Core 既有文件与既有测试、`Package.swift`、CI 工作流。
