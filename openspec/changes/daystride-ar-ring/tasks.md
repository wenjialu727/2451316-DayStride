# Tasks: daystride-ar-ring

## 1. Core：圆环几何

- [x] 1.1 `Sources/DayStrideCore/AR/RingGeometry.swift`：`RingSegment`、`defaultGapFraction = 0.08`、`minimumUsableRatio = 0.1`
- [x] 1.2 `segments(planned:completed:gapFraction:)`：`planned <= 0` 返回空，等分槽位并留间隙，前 `done` 个标记已填
- [x] 1.3 `overallFraction(planned:completed:)`：无计划返回 0，其余夹在 0...1

## 2. 单元测试

- [x] 2.1 `Tests/DayStrideCoreTests/RingGeometryTests.swift` 八个用例：无计划、1/1、4/2、6/6 全填、负数、相邻间隙、扇区宽度与整圈边界、整体完成度三例

## 3. App：AR 渲染

- [x] 3.1 `App/AR/WeeklyRingARView.swift`：`ZStack` + 顶部 caption + `ARRingContainer`
- [x] 3.2 `ARWorldTrackingConfiguration` 开 `planeDetection = [.horizontal]` 并 `session.run`
- [x] 3.3 `AnchorEntity(plane: .horizontal, minimumBounds: [0.2, 0.2])` 挂载圆环实体
- [x] 3.4 每个扇区一个方块，半径 0.12、宽 0.03，已填蓝、未填半透明灰，按中点角度定位与朝向

## 4. App：入口

- [x] 4.1 `TodayView` 新增 `weekPlanned` / `weekCompleted` 与 `showARRing` 状态
- [x] 4.2 新增「本周进度（AR）」分区，按钮在无计划时禁用，caption 按状态切换
- [x] 4.3 `.sheet(isPresented:)` 呈现 AR 视图，保留既有 `.sheet(item: $sheetUnit)`
- [x] 4.4 `project.yml` 相机文案补充 AR 说明

## 5. 验证

- [x] 5.1 `npx --no-install openspec validate daystride-ar-ring --strict`
- [x] 5.2 `npx --no-install openspec validate --all --strict`（14 passed）
- [ ] 5.3 `swift test`：本机 Windows 无 Swift 工具链，未跑，由 CI `swiftpm` job 执行
- [ ] 5.4 `xcodebuild`：本机无 Xcode，未跑，由 CI `app` job 执行
- [ ] 5.5 AR 落地效果：模拟器无相机与平面，只能在 SE2 真机确认
